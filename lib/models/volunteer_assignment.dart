/// Row of `volunteer_assignments` (FR-VOL-01/02).
class VolunteerAssignment {
  const VolunteerAssignment({
    required this.id,
    required this.eventId,
    required this.volunteerId,
    this.eventTitle,
    this.eventDate,
    this.volunteerName,
    this.volunteerEmail,
    this.assignedAt,
  });

  final String id;
  final String eventId;
  final String volunteerId;
  final String? eventTitle;
  final DateTime? eventDate;
  final String? volunteerName;
  final String? volunteerEmail;
  final DateTime? assignedAt;

  factory VolunteerAssignment.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }

    final event = asMap(json['events']);
    final volunteer = asMap(json['profiles']);

    return VolunteerAssignment(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      volunteerId: json['volunteer_id'] as String,
      eventTitle: event?['title'] as String?,
      eventDate: event?['event_date'] == null
          ? null
          : DateTime.tryParse(event!['event_date'] as String),
      volunteerName: volunteer?['full_name'] as String?,
      volunteerEmail: volunteer?['email'] as String?,
      assignedAt: json['assigned_at'] == null
          ? null
          : DateTime.tryParse(json['assigned_at'] as String),
    );
  }
}
