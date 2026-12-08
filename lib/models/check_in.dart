/// Row of `check_ins`. At most one successful check-in per ticket is
/// enforced by a UNIQUE constraint + transactional RPC (FR-TKT-10).
class CheckIn {
  const CheckIn({
    required this.id,
    required this.ticketId,
    required this.volunteerId,
    required this.checkedInAt,
    this.attendeeName,
  });

  final String id;
  final String ticketId;
  final String volunteerId;
  final DateTime checkedInAt;
  final String? attendeeName;

  factory CheckIn.fromJson(Map<String, dynamic> json) {
    return CheckIn(
      id: json['id'] as String,
      ticketId: json['ticket_id'] as String,
      volunteerId: json['volunteer_id'] as String,
      checkedInAt:
          DateTime.tryParse(json['checked_in_at'] as String? ?? '') ??
              DateTime.now(),
      attendeeName: json['attendee_name'] as String?,
    );
  }
}
