import '../models/event_report.dart';
import 'base_repository.dart';

/// Event reporting (FR-REG-12, FR-ADM-05).
class ReportRepository extends BaseRepository {
  Future<void> submit({
    required String eventId,
    required String reportedBy,
    required String reason,
    String? comment,
  }) async {
    await client.from('event_reports').insert({
      'event_id': eventId,
      'reported_by': reportedBy,
      'reason': reason,
      'comment': comment,
    });
  }

  Future<List<EventReport>> listOpen() async {
    final rows = await client
        .from('event_reports')
        .select(
          '*, events(title), '
          'profiles!event_reports_reported_by_fkey(full_name)',
        )
        .eq('status', 'open')
        .order('created_at', ascending: true)
        .limit(100);
    return rows.map(EventReport.fromJson).toList();
  }

  /// Recent closed reports for the administrator's review history. Results are
  /// bounded; pagination is still required for large installations.
  Future<List<EventReport>> listClosed() async {
    final rows = await client
        .from('event_reports')
        .select(
          '*, events(title), '
          'profiles!event_reports_reported_by_fkey(full_name)',
        )
        .inFilter('status', ['resolved', 'dismissed'])
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(EventReport.fromJson).toList();
  }

  Future<void> setStatus(String reportId, String status) async {
    final updated = await client
        .from('event_reports')
        .update({'status': status})
        .eq('id', reportId)
        .eq('status', 'open')
        .select('id')
        .maybeSingle();
    if (updated == null) throw StateError('This report is no longer open.');
  }
}
