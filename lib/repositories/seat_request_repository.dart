import '../models/seat_request.dart';
import 'base_repository.dart';

/// Additional-seat requests (FR-SEA-01..08, UC-04).
/// Policy: 2–3 seats per request (FR-SEA-02); capacity changes only
/// after admin approval (FR-SEA-06/07).
class SeatRequestRepository extends BaseRepository {
  Future<void> request({
    required String eventId,
    required String organizerId,
    required int quantity,
    required String reason,
  }) async {
    if (quantity < 2 || quantity > 3) {
      throw const FormatException(
        'You can request 2 or 3 additional seats per request.',
      );
    }
    await client.from('seat_requests').insert({
      'event_id': eventId,
      'organizer_id': organizerId,
      'quantity': quantity,
      'reason': reason,
    });
  }

  Future<List<SeatRequest>> forEvent(String eventId) async {
    final rows = await client
        .from('seat_requests')
        .select('*, events(title)')
        .eq('event_id', eventId)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(SeatRequest.fromJson).toList();
  }

  Future<int> maxSeatsAllowed() async => (await client.rpc('max_seats_allowed')) as int;

  Future<bool> hasPending(String eventId) async {
    final rows = await client
        .from('seat_requests')
        .select('id')
        .eq('event_id', eventId)
        .eq('status', 'pending')
        .limit(1);
    return rows.isNotEmpty;
  }
}
