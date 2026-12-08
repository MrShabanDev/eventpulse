import 'enums.dart';

/// Row of `registrations`.
class Registration {
  const Registration({
    required this.id,
    required this.eventId,
    required this.attendeeId,
    required this.status,
    this.ticketCode,
    this.eventTitle,
    this.eventDate,
    this.posterUrl,
    this.attendeeName,
    this.attendeeEmail,
    this.checkedIn = false,
    this.createdAt,
  });

  final String id;
  final String eventId;
  final String attendeeId;
  final RegistrationStatus status;
  final String? ticketCode;

  /// Joined display fields.
  final String? eventTitle;
  final DateTime? eventDate;
  final String? posterUrl;
  final String? attendeeName;
  final String? attendeeEmail;
  final bool checkedIn;
  final DateTime? createdAt;

  bool get isConfirmed => status == RegistrationStatus.confirmed;

  factory Registration.fromJson(Map<String, dynamic> json) {
    // Accept both object and single-element-list relation shapes.
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }

    final event = asMap(json['events']);
    final attendee = asMap(json['profiles']);
    final ticket = asMap(json['tickets']);

    return Registration(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      attendeeId: json['attendee_id'] as String,
      status: RegistrationStatusX.fromValue(json['status'] as String?),
      ticketCode: ticket?['ticket_code'] as String?,
      eventTitle: event?['title'] as String?,
      eventDate: event?['event_date'] == null
          ? null
          : DateTime.tryParse(event!['event_date'] as String),
      posterUrl: event?['poster_url'] as String?,
      attendeeName: attendee?['full_name'] as String?,
      attendeeEmail: attendee?['email'] as String?,
      checkedIn: (json['checked_in'] as bool?) ?? false,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}
