import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import '../models/registration.dart';
import '../models/ticket.dart';
import 'base_repository.dart';

/// Registration + ticket retrieval (FR-REG-05..11, FR-TKT-01..04).
///
/// Registration goes through the `register_for_event` RPC which performs
/// atomic capacity checks, duplicate prevention and ticket generation
/// server-side (NFR-REL-01/03/05, BR-06/07).
class RegistrationRepository extends BaseRepository {
  /// Registers the current attendee and returns the issued ticket.
  Future<Ticket> registerForEvent(String eventId) async {
    final result = await client.rpc(
      'register_for_event',
      params: {'p_event_id': eventId},
    );
    final map = Map<String, dynamic>.from(result as Map);
    return Ticket.fromJson(map);
  }

  /// Idempotent retry: if the attendee is already registered, return the
  /// existing ticket instead of creating a duplicate (UC-03 alt flow).
  Future<Ticket?> existingTicket(String eventId, String attendeeId) async {
    final rows = await client
        .from('registrations')
        .select('*, tickets(*), events(title, event_date, poster_url)')
        .eq('event_id', eventId)
        .eq('attendee_id', attendeeId)
        .eq('status', 'confirmed')
        .limit(1);
    if (rows.isEmpty) return null;
    final reg = Registration.fromJson(rows.first);
    if (reg.ticketCode == null) return null;
    return Ticket(
      id: reg.id,
      registrationId: reg.id,
      eventId: eventId,
      ticketCode: reg.ticketCode!,
      status: reg.isConfirmed
          ? (reg.checkedIn ? TicketStatus.used : TicketStatus.valid)
          : TicketStatus.invalidated,
      eventTitle: reg.eventTitle,
      eventDate: reg.eventDate,
      attendeeName: reg.attendeeName,
    );
  }

  Future<List<Registration>> myRegistrations(String attendeeId) async {
    final rows = await client
        .from('registrations')
        .select(
          '*, events(title, event_date, poster_url), '
          'profiles!registrations_attendee_id_fkey(full_name, email), '
          'tickets(ticket_code)',
        )
        .eq('attendee_id', attendeeId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Registration.fromJson).toList();
  }

  Future<List<Ticket>> myTickets(String attendeeId) async {
    final rows = await client
        .from('tickets')
        .select(
          '*, events(title, event_date), '
          'registrations!inner(attendee_id, profiles!registrations_attendee_id_fkey(full_name)), '
          'check_ins(checked_in_at)',
        )
        .eq('registrations.attendee_id', attendeeId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Ticket.fromJson).toList();
  }

  /// Organizer attendee list for one of their events (FR-RPT-03).
  Future<List<Registration>> registrationsForEvent(String eventId) async {
    final rows = await client
        .from('registrations')
        .select(
          '*, events(title, event_date, poster_url), '
          'profiles!registrations_attendee_id_fkey(full_name, email), '
          'tickets(ticket_code)',
        )
        .eq('event_id', eventId)
        .order('created_at', ascending: true)
        .limit(500);
    return rows.map(Registration.fromJson).toList();
  }

  Future<void> cancelRegistration(String registrationId) async {
    await client
        .from('registrations')
        .update({'status': 'cancelled'})
        .eq('id', registrationId);
  }
}
