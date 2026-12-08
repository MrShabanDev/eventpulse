import '../models/feedback.dart';
import 'base_repository.dart';

/// Optional attendee feedback (FR-FBK-01..04, UC-08).
class FeedbackRepository extends BaseRepository {
  Future<void> submit({
    required String eventId,
    required String attendeeId,
    required int rating,
    String? comment,
  }) async {
    await client.from('feedback').insert({
      'event_id': eventId,
      'attendee_id': attendeeId,
      'rating': rating,
      'comment': comment,
    });
  }

  Future<bool> hasSubmitted(String eventId, String attendeeId) async {
    final rows = await client
        .from('feedback')
        .select('id')
        .eq('event_id', eventId)
        .eq('attendee_id', attendeeId)
        .limit(1);
    return rows.isNotEmpty;
  }

  /// Organizer view for their own events (FR-FBK-04).
  Future<List<EventFeedback>> forEvent(String eventId) async {
    final rows = await client
        .from('feedback')
        .select('*, profiles!feedback_attendee_id_fkey(full_name)')
        .eq('event_id', eventId)
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(EventFeedback.fromJson).toList();
  }
}
