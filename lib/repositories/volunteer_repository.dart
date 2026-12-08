import '../models/volunteer_assignment.dart';
import 'base_repository.dart';

/// Volunteer assignment + assigned-event listing (FR-VOL-01..04).
class VolunteerRepository extends BaseRepository {
  /// Events assigned to the signed-in volunteer (FR-VOL-03, IF-UI-02).
  Future<List<VolunteerAssignment>> myAssignments(String volunteerId) async {
    final rows = await client
        .from('volunteer_assignments')
        .select('*, events(title, event_date)')
        .eq('volunteer_id', volunteerId)
        .order('assigned_at', ascending: false)
        .limit(100);
    return rows.map(VolunteerAssignment.fromJson).toList();
  }

  /// Volunteers assigned to an organizer's event (FR-VOL-01).
  Future<List<VolunteerAssignment>> assignmentsForEvent(String eventId) async {
    final rows = await client
        .from('volunteer_assignments')
        .select(
          '*, events(title, event_date), '
          'profiles!volunteer_assignments_volunteer_id_fkey(full_name, email)',
        )
        .eq('event_id', eventId)
        .order('assigned_at', ascending: true)
        .limit(100);
    return rows.map(VolunteerAssignment.fromJson).toList();
  }

  /// Assigns any registered user as a volunteer for the event.
  Future<void> assign(String eventId, String volunteerId) async {
    await client.from('volunteer_assignments').insert({
      'event_id': eventId,
      'volunteer_id': volunteerId,
    });
  }

  /// Removes an assignment (FR-VOL-02).
  Future<void> remove(String assignmentId) async {
    await client
        .from('volunteer_assignments')
        .delete()
        .eq('id', assignmentId);
  }

  /// Eligible users an organizer can pick from (registered users who are
  /// not the organizer themselves). Volunteers are regular accounts with
  /// an event-level assignment (OD-13).
  Future<List<Map<String, dynamic>>> eligibleUsers(String organizerId) async {
    final rows = await client
        .from('profiles')
        .select('id, full_name, email, role')
        .neq('id', organizerId)
        .order('full_name', ascending: true)
        .limit(100);
    return rows;
  }
}
