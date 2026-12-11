import '../models/registration.dart';
import '../models/ticket.dart';
import 'base_repository.dart';

/// Registration + ticket retrieval (FR-REG-05..11, FR-TKT-01..04).
///
/// Registration goes through the `register_for_event` RPC which performs
/// atomic capacity checks, duplicate prevention and ticket generation
/// server-side (NFR-REL-01/03/05, BR-06/07).
class RegistrationRepository extends BaseRepository {
  static const _ticketSelect =
      '*, events(title, event_date, start_time, end_time, venue), '
      'registrations!inner(attendee_id, profiles!registrations_attendee_id_fkey(full_name)), '
      'check_ins(checked_in_at)';

  /// Registers the current attendee and returns the issued ticket.
  Future<Ticket> registerForEvent(String eventId) async {
    final result = await client.rpc(
      'register_for_event',
      params: {'p_event_id': eventId},
    );
    final map = Map<String, dynamic>.from(result as Map);
    return Ticket.fromJson(map);
  }

  /// Idempotent retry: if the attendee is already registered, return the
  /// existing ticket instead of creating a duplicate (UC-03 alt flow).
  Future<Ticket?> existingTicket(String eventId, String attendeeId) async {
    final rows = await client
        .from('registrations')
        .select(
          '*, tickets(*), events(title, event_date, start_time, end_time, venue), profiles!registrations_attendee_id_fkey(full_name)',
        )
        .eq('event_id', eventId)
        .eq('attendee_id', attendeeId)
        .eq('status', 'confirmed')
        .limit(1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final related = row['tickets'];
    final rawTicket = related is List
        ? (related.isEmpty ? null : related.first)
        : related;
    if (rawTicket is! Map) return null;
    return Ticket.fromJson({
      ...Map<String, dynamic>.from(rawTicket),
      'events': row['events'],
      'registrations': {'profiles': row['profiles']},
    });
  }

  Future<List<Registration>> myRegistrations(String attendeeId) async {
    final rows = await client
        .from('registrations')
        .select(
          '*, events(title, event_date, poster_url), '
          'profiles!registrations_attendee_id_fkey(full_name, email), '
          'tickets(ticket_code)',
        )
        .eq('attendee_id', attendeeId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Registration.fromJson).toList();
  }

  Future<List<Ticket>> myTickets(String attendeeId) async {
    final rows = await client
        .from('tickets')
        .select(_ticketSelect)
        .eq('registrations.attendee_id', attendeeId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Ticket.fromJson).toList();
  }

  /// Resolve one ticket for the current attendee, independent of the bounded
  /// ticket list. The attendee filter complements the database's RLS policy.
  Future<Ticket?> myTicketById(String ticketId, String attendeeId) async {
    final row = await client
        .from('tickets')
        .select(_ticketSelect)
        .eq('id', ticketId)
        .eq('registrations.attendee_id', attendeeId)
        .maybeSingle();
    return row == null ? null : Ticket.fromJson(row);
  }

  /// Organizer attendee list for one of their events (FR-RPT-03).
  Future<List<Registration>> registrationsForEvent(String eventId) async {
    final rows = await client.rpc('event_registration_list', params: {'p_event_id': eventId});
    return (rows as List).map((row) => Registration.fromJson(Map<String, dynamic>.from(row as Map))).toList();
  }

}
