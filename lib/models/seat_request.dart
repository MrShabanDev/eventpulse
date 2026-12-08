import 'enums.dart';

/// Row of `seat_requests` (FR-SEA-01..08).
class SeatRequest {
  const SeatRequest({
    required this.id,
    required this.eventId,
    required this.organizerId,
    required this.quantity,
    required this.reason,
    required this.status,
    this.eventTitle,
    this.decidedBy,
    this.decidedAt,
    this.createdAt,
  });

  final String id;
  final String eventId;
  final String organizerId;
  final int quantity;
  final String reason;
  final SeatRequestStatus status;
  final String? eventTitle;
  final String? decidedBy;
  final DateTime? decidedAt;
  final DateTime? createdAt;

  factory SeatRequest.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }
    final event = asMap(json['events']);

    return SeatRequest(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      organizerId: json['organizer_id'] as String,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      reason: (json['reason'] as String?) ?? '',
      status: SeatRequestStatusX.fromValue(json['status'] as String?),
      eventTitle: event?['title'] as String?,
      decidedBy: json['decided_by'] as String?,
      decidedAt: json['decided_at'] == null
          ? null
          : DateTime.tryParse(json['decided_at'] as String),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}
