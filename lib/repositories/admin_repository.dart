import '../models/audit_record.dart';
import '../models/category.dart';
import '../models/platform_setting.dart';
import '../models/seat_request.dart';
import 'base_repository.dart';

/// Administrator operations (FR-ADM-01..07).
///
/// Sensitive decisions (event approval, seat approval) go through RPCs so
/// status changes, audit records and notifications are written atomically
/// server-side (FR-EVT-11, FR-SEA-08, FR-ADM-07).
class AdminRepository extends BaseRepository {
  Future<void> approveEvent(String eventId) async {
    await client.rpc('approve_event', params: {'p_event_id': eventId});
  }

  Future<void> rejectEvent(String eventId, String reason) async {
    await client.rpc(
      'reject_event',
      params: {'p_event_id': eventId, 'p_reason': reason},
    );
  }

  Future<List<SeatRequest>> pendingSeatRequests() async {
    final rows = await client
        .from('seat_requests')
        .select('*, events(title)')
        .eq('status', 'pending')
        .order('created_at', ascending: true)
        .limit(100);
    return rows.map(SeatRequest.fromJson).toList();
  }

  Future<void> decideSeatRequest({
    required String requestId,
    required bool approved,
  }) async {
    await client.rpc(
      'decide_seat_request',
      params: {
        'p_request_id': requestId,
        'p_approved': approved,
      },
    );
  }

  Future<void> createCategory(String name) async {
    await client.from('categories').insert({'name': name});
  }

  Future<void> renameCategory(String id, String name) async {
    await client.from('categories').update({'name': name}).eq('id', id).select('id').single();
  }

  Future<void> setCategoryActive(String id, bool active) async {
    await client
        .from('categories')
        .update({'is_active': active}).eq('id', id).select('id').single();
  }

  Future<List<Category>> allCategories() async {
    final rows = await client
        .from('categories')
        .select()
        .order('name', ascending: true);
    return rows.map(Category.fromJson).toList();
  }

  Future<List<PlatformSetting>> listSettings() async {
    final rows = await client
        .from('platform_settings')
        .select()
        .order('key', ascending: true);
    return rows.map(PlatformSetting.fromJson).toList();
  }

  Future<void> updateSetting(String key, String value) async {
    await client.from('platform_settings').upsert({
      'key': key,
      'value': value,
      'updated_at': DateTime.now().toIso8601String(),
    }).select('key').single();
  }

  Future<List<AuditRecord>> auditLog({int limit = 100}) async {
    final rows = await client
        .from('audit_records')
        .select('*, profiles!audit_records_admin_id_fkey(full_name)')
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(AuditRecord.fromJson).toList();
  }
}
