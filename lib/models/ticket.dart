import 'enums.dart';

/// Row of `tickets`. The QR payload is ONLY the opaque ticket code —
/// no personal information is embedded (FR-TKT-02, NFR-PRV-05).
class Ticket {
  const Ticket({
    required this.id,
    required this.registrationId,
    required this.eventId,
    required this.ticketCode,
    required this.status,
    this.eventTitle,
    this.eventDate,
    this.eventStartTime,
    this.eventEndTime,
    this.eventVenue,
    this.attendeeName,
    this.checkedInAt,
    this.createdAt,
  });

  final String id;
  final String registrationId;
  final String eventId;
  final String ticketCode;
  final TicketStatus status;
  final String? eventTitle;
  final DateTime? eventDate;
  final DateTime? eventStartTime;
  final DateTime? eventEndTime;
  final String? eventVenue;
  final String? attendeeName;
  final DateTime? checkedInAt;
  final DateTime? createdAt;

  bool get isValid => status == TicketStatus.valid;
  bool get isUsed => status == TicketStatus.used;

  factory Ticket.fromJson(Map<String, dynamic> json) {
    // PostgREST returns to-one relations as objects and to-many as lists;
    // accept both so parsing never breaks on cardinality changes.
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }

    final event = asMap(json['events']);
    final registration = asMap(json['registrations']);
    final checkIn = asMap(json['check_ins']);

    return Ticket(
      id: json['id'] as String,
      registrationId: json['registration_id'] as String,
      eventId: json['event_id'] as String,
      ticketCode: (json['ticket_code'] as String?) ?? '',
      status: TicketStatusX.fromValue(json['status'] as String?),
      eventTitle: event?['title'] as String?,
      eventDate: event?['event_date'] == null
          ? null
          : DateTime.tryParse(event!['event_date'] as String),
      eventStartTime: DateTime.tryParse(event?['start_time'] as String? ?? ''),
      eventEndTime: DateTime.tryParse(event?['end_time'] as String? ?? ''),
      eventVenue: event?['venue'] as String?,
      attendeeName: asMap(registration?['profiles'])?['full_name'] as String?,
      checkedInAt: checkIn?['checked_in_at'] == null
          ? null
          : DateTime.tryParse(checkIn!['checked_in_at'] as String),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}
