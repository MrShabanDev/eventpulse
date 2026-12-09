import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../models/app_event.dart';
import '../models/category.dart';
import '../models/enums.dart';
import 'base_repository.dart';

/// Event CRUD + discovery (FR-EVT-*, FR-REG-01..04).
class EventRepository extends BaseRepository {
  static const String _selectWithJoins =
      '*, categories(name), profiles!events_organizer_id_fkey(full_name)';

  /// Approved upcoming events for attendee discovery (FR-REG-01).
  Future<List<AppEvent>> listApproved({
    String? search,
    String? categoryId,
  }) async {
    var query = client
        .from('events')
        .select(_selectWithJoins)
        .eq('status', EventStatus.approved.value)
        .gte('event_date', DateTime.now().toIso8601String().substring(0, 10));

    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim();
      query = query.or(
        'title.ilike.%$q%,description.ilike.%$q%,venue.ilike.%$q%',
      );
    }
    final rows = await query.order('event_date', ascending: true).limit(100);
    return rows.map(AppEvent.fromJson).toList();
  }

  Future<AppEvent> getById(String eventId) async {
    final row = await client
        .from('events')
        .select(_selectWithJoins)
        .eq('id', eventId)
        .single();
    final event = AppEvent.fromJson(row);
    if (event.organizerName != null) return event;
    final name = await client.rpc('event_organizer_name', params: {'p_event_id': eventId});
    return AppEvent.fromJson({...row, 'profiles': {'full_name': name}});
  }

  /// Look up an event by a client-generated draft ID before a retry. A null
  /// result means no visible row; network/authorization errors are not hidden.
  Future<AppEvent?> findByIdForSave(String eventId) async {
    final row = await client
        .from('events')
        .select()
        .eq('id', eventId)
        .maybeSingle();
    return row == null ? null : AppEvent.fromJson(row);
  }

  /// Organizer's own events (FR-EVT-05/06).
  Future<List<AppEvent>> listMine(String organizerId) async {
    final rows = await client
        .from('events')
        .select(_selectWithJoins)
        .eq('organizer_id', organizerId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(AppEvent.fromJson).toList();
  }

  Future<AppEvent> create(AppEvent event) async {
    final row = await client
        .from('events')
        .insert({
          ...event.toJson(),
          if (event.id.isNotEmpty) 'id': event.id,
        })
        .select(_selectWithJoins)
        .single();
    return AppEvent.fromJson(row);
  }

  Future<void> update(AppEvent event) async {
    final changes = event.toJson()..remove('organizer_id')..remove('status');
    await client.from('events').update(changes).eq('id', event.id).select('id').single();
  }

  /// Draft/Rejected → Pending Review (UC-01, UC-02).
  /// Validates completeness server-side via the `submit_event_for_review`
  /// RPC so a half-filled event can never be published for review.
  Future<void> submitForReview(String eventId) async {
    await client.rpc(
      'submit_event_for_review',
      params: {'p_event_id': eventId},
    );
  }

  /// Authorized cancel: invalidates tickets + notifies (FR-EVT-13/14).
  Future<void> cancel(String eventId) async {
    await client.rpc('cancel_event', params: {'p_event_id': eventId});
  }

  /// Uploads to the private bucket and stores a bucket-relative object path.
  Future<String> uploadPoster({
    required String eventId,
    required Uint8List bytes,
    required String contentType,
    required String extension,
  }) async {
    final path = '$eventId/poster.$extension';
    await client.storage
        .from(AppConfig.posterBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return path;
  }

  /// Admin review queue (FR-ADM-02).
  Future<List<AppEvent>> listByStatus(EventStatus status) async {
    final rows = await client
        .from('events')
        .select(_selectWithJoins)
        .eq('status', status.value)
        .order('created_at', ascending: true)
        .limit(100);
    return rows.map(AppEvent.fromJson).toList();
  }

  Future<List<Category>> listCategories({bool activeOnly = true}) async {
    var query = client.from('categories').select();
    if (activeOnly) query = query.eq('is_active', true);
    final rows = await query.order('name', ascending: true);
    return rows.map(Category.fromJson).toList();
  }
}
