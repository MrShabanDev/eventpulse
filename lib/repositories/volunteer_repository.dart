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
    final rows = await client.rpc('event_volunteer_list', params: {'p_event_id': eventId});
    return (rows as List).map((row) => VolunteerAssignment.fromJson(Map<String, dynamic>.from(row as Map))).toList();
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
        .eq('id', assignmentId).select('id').single();
  }

  /// Look up one active user by exact email, without exposing all profiles.
  Future<Map<String, dynamic>?> lookupVolunteer(String eventId, String email) async {
    final rows = await client.rpc('lookup_volunteer', params: {
      'p_event_id': eventId,
      'p_email': email.trim(),
    });
    final users = rows as List;
    if (users.isEmpty) return null;
    return Map<String, dynamic>.from(users.first as Map);
  }
}
