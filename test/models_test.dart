import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserProfile.fromJson', () {
    test('parses a full profile row', () {
      final profile = UserProfile.fromJson({
        'id': 'u1',
        'email': 'a@example.com',
        'full_name': 'Test User',
        'phone': '+920000000000',
        'role': 'organizer',
        'account_status': 'active',
        'organization_name': 'Org',
      });
      expect(profile.role, UserRole.organizer);
      expect(profile.isOrganizer, isTrue);
      expect(profile.initials, 'TU');
      expect(profile.pushEnabled, isTrue);
      expect(profile.emailEnabled, isTrue);
      expect(profile.copyWith(pushEnabled: false).pushEnabled, isFalse);
      expect(profile.toUpdateJson().containsKey('fcm_token'), isFalse);
    });

    test('can clear optional profile information without clearing other fields', () {
      const profile = UserProfile(
        id: 'u', email: 'a@example.test', fullName: 'A', phone: '123',
        role: UserRole.attendee, status: AccountStatus.active,
        university: 'Old university', department: 'Physics',
      );
      final updated = profile.copyWith(clearUniversity: true);
      expect(updated.university, isNull);
      expect(updated.department, 'Physics');
      expect(updated.toUpdateJson()['university'], isNull);
    });

    test('defaults unknown role to attendee', () {
      final profile = UserProfile.fromJson({
        'id': 'u2',
        'email': 'b@example.com',
        'full_name': 'B',
        'phone': '0300',
        'role': 'something-else',
        'account_status': 'active',
      });
      expect(profile.role, UserRole.attendee);
    });
  });

  group('AppEvent', () {
    test('computes seats left and full state', () {
      final event = AppEvent(
        id: 'e1',
        organizerId: 'o1',
        title: 'T',
        description: 'D',
        categoryId: 'c1',
        date: DateTime(2026, 12, 20),
        startTime: DateTime(2026, 12, 20, 10),
        endTime: DateTime(2026, 12, 20, 12),
        venue: 'Hall',
        capacity: 100,
        status: EventStatus.approved,
        registrationCount: 100,
      );
      expect(event.seatsLeft, 0);
      expect(event.isFull, isTrue);
    });

    test('serializes event instants with an explicit UTC offset', () {
      final start = DateTime(2030, 1, 2, 10);
      final end = DateTime(2030, 1, 2, 12);
      final event = AppEvent(
        id: 'e', organizerId: 'o', title: 'T', description: 'D',
        categoryId: 'c', date: DateTime(2030, 1, 2),
        startTime: start, endTime: end, venue: 'Hall', capacity: 10,
        status: EventStatus.draft,
      );
      final json = event.toJson();
      expect((json['start_time'] as String).endsWith('Z'), isTrue);
      expect(DateTime.parse(json['start_time'] as String), start.toUtc());
      expect(DateTime.parse(json['end_time'] as String), end.toUtc());
      expect(json['event_date'], '2030-01-02');
    });

    test('parses joined category and organizer names', () {
      final event = AppEvent.fromJson({
        'id': 'e2',
        'organizer_id': 'o1',
        'title': 'Conf',
        'description': 'Desc',
        'category_id': 'c1',
        'event_date': '2026-12-20',
        'start_time': '2026-12-20T10:00:00Z',
        'end_time': '2026-12-20T12:00:00Z',
        'venue': 'Hall A',
        'capacity': 50,
        'status': 'approved',
        'categories': {'name': 'Conference'},
        'profiles': {'full_name': 'Org Name'},
      });
      expect(event.categoryName, 'Conference');
      expect(event.organizerName, 'Org Name');
      expect(event.status, EventStatus.approved);
    });
  });

  group('Enums', () {
    test('round-trip event status values', () {
      for (final status in EventStatus.values) {
        expect(EventStatusX.fromValue(status.value), status);
      }
    });

    test('uses PostgreSQL snake_case for multiword values', () {
      expect(EventStatus.pendingReview.value, 'pending_review');
      expect(
        EventStatusX.fromValue('pending_review'),
        EventStatus.pendingReview,
      );
      expect(AccountStatus.deletionRequested.value, 'deletion_requested');
      expect(
        AccountStatusX.fromValue('deletion_requested'),
        AccountStatus.deletionRequested,
      );
      expect(
        NotificationType.registrationConfirmed.value,
        'registration_confirmed',
      );
      expect(
        NotificationTypeX.fromValue('review_decision'),
        NotificationType.reviewDecision,
      );
    });

    test('unknown values fall back safely', () {
      expect(EventStatusX.fromValue('nope'), EventStatus.draft);
      expect(UserRoleX.fromValue(null), UserRole.attendee);
    });
  });
}
