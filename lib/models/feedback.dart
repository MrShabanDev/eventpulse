/// Row of `feedback` (FR-FBK-01..04). Optional, one per attendee+event.
class EventFeedback {
  const EventFeedback({
    required this.id,
    required this.eventId,
    required this.attendeeId,
    required this.rating,
    this.comment,
    this.attendeeName,
    this.createdAt,
  });

  final String id;
  final String eventId;
  final String attendeeId;
  final int rating; // 1..5
  final String? comment;
  final String? attendeeName;
  final DateTime? createdAt;

  factory EventFeedback.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }
    final attendee = asMap(json['profiles']);

    return EventFeedback(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      attendeeId: json['attendee_id'] as String,
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String?,
      attendeeName: attendee?['full_name'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}
