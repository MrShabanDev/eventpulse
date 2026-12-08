import 'enums.dart';

/// Row of `event_reports` (FR-REG-12, FR-ADM-05).
class EventReport {
  const EventReport({
    required this.id,
    required this.eventId,
    required this.reportedBy,
    required this.reason,
    this.comment,
    required this.status,
    this.eventTitle,
    this.reporterName,
    this.createdAt,
  });

  final String id;
  final String eventId;
  final String reportedBy;
  final String reason;
  final String? comment;
  final ReportStatus status;
  final String? eventTitle;
  final String? reporterName;
  final DateTime? createdAt;

  factory EventReport.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }
    final event = asMap(json['events']);
    final reporter = asMap(json['profiles']);

    return EventReport(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      reportedBy: json['reported_by'] as String,
      reason: (json['reason'] as String?) ?? '',
      comment: json['comment'] as String?,
      status: ReportStatusX.fromValue(json['status'] as String?),
      eventTitle: event?['title'] as String?,
      reporterName: reporter?['full_name'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}
