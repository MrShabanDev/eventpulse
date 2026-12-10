import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/check_in.dart';
import '../models/enums.dart';
import '../models/ticket_verification.dart';
import 'base_repository.dart';

/// Online QR verification (FR-TKT-05..11, UC-05).
///
/// Verification is a single transactional RPC (`verify_ticket`) that
/// checks ticket validity, event status, volunteer assignment and prior
/// check-in, then records the check-in atomically — so simultaneous
/// scans can never produce two successful check-ins (FR-TKT-10).
class TicketRepository extends BaseRepository {
  Future<TicketVerification> verifyTicket({
    required String ticketCode,
    required String eventId,
  }) async {
    try {
      final result = await client.rpc(
        'verify_ticket',
        params: {'p_ticket_code': ticketCode, 'p_event_id': eventId},
      );
      return TicketVerification.fromJson(Map<String, dynamic>.from(result as Map));
    } on PostgrestException catch (e) {
      final message = e.message.toLowerCase();
      if (message.contains('already') || message.contains('checked')) {
        return const TicketVerification(outcome: VerificationOutcome.alreadyUsed);
      }
      if (message.contains('cancelled')) {
        return const TicketVerification(outcome: VerificationOutcome.cancelledEvent);
      }
      if (message.contains('different event') || message.contains('wrong')) {
        return const TicketVerification(outcome: VerificationOutcome.wrongEvent);
      }
      if (message.contains('assigned') || message.contains('permission')) {
        return const TicketVerification(outcome: VerificationOutcome.notAssigned);
      }
      if (message.contains('invalid')) {
        return const TicketVerification(outcome: VerificationOutcome.invalid);
      }
      rethrow;
    }
  }

  Future<List<CheckIn>> recentCheckIns(String eventId) async {
    final rows = await client
        .from('check_ins')
        .select('*, tickets!inner(event_id)')
        .eq('tickets.event_id', eventId)
        .order('checked_in_at', ascending: false)
        .limit(50);
    return rows.map(CheckIn.fromJson).toList();
  }
}
