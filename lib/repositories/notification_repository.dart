import '../models/app_notification.dart';
import '../models/enums.dart';
import 'base_repository.dart';

/// In-app notifications (FR-NTF-07). Push delivery itself is FCM;
/// these rows are the durable, queryable copy.
class NotificationRepository extends BaseRepository {
  Future<List<AppNotification>> myNotifications(String userId) async {
    final rows = await client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(AppNotification.fromJson).toList();
  }

  /// Initial query plus Supabase Realtime changes for this account.
  Stream<List<AppNotification>> watchMyNotifications(String userId) => client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', userId)
      .order('created_at', ascending: false)
      .limit(1000)
      .map((rows) => rows.map(AppNotification.fromJson).toList());

  Future<int> unreadCount(String userId) async {
    final rows = await client
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false)
        .limit(1000);
    return rows.length;
  }

  Future<void> markRead(String notificationId) async {
    await client
        .from('notifications')
        .update({'is_read': true}).eq('id', notificationId).select('id').single();
  }

  Future<void> markAllRead(String userId) async {
    await client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  /// Inserts a notification row (used by Edge Functions / admin actions;
  /// RLS restricts direct inserts to service role in production).
  Future<void> create(AppNotification notification) async {
    await client.from('notifications').insert({
      'user_id': notification.userId,
      'type': notification.type.value,
      'title': notification.title,
      'body': notification.body,
      'related_event_id': notification.relatedEventId,
    });
  }
}
