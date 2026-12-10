import 'enums.dart';

/// Minimal receipt returned only after an authorized online ticket scan.
class TicketVerification {
  const TicketVerification({
    required this.outcome,
    this.attendeeName,
    this.checkedInAt,
  });

  final VerificationOutcome outcome;
  final String? attendeeName;
  final DateTime? checkedInAt;

  factory TicketVerification.fromJson(Map<String, dynamic> json) {
    final outcome = VerificationOutcome.values.firstWhere(
      (value) => value.name == json['outcome'],
      orElse: () => VerificationOutcome.unknown,
    );
    // Never display identity details for invalid, wrong-event or unauthorized
    // outcomes, even if an unexpected server response contains them.
    final showReceipt = outcome == VerificationOutcome.success ||
        outcome == VerificationOutcome.alreadyUsed;
    final name = json['attendee_name'];
    final timestamp = json['checked_in_at'];
    return TicketVerification(
      outcome: outcome,
      attendeeName: showReceipt && name is String && name.trim().isNotEmpty ? name : null,
      checkedInAt: showReceipt && timestamp is String ? DateTime.tryParse(timestamp) : null,
    );
  }
}
