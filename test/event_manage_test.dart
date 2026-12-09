import 'dart:async';

import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/event_repository.dart';
import 'package:eventpulse/screens/organizer/event_manage_screen.dart';
import 'package:eventpulse/widgets/ep/ep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _organizer = UserProfile(id: 'organizer', email: 'org@example.test', fullName: 'Organizer',
    phone: '', role: UserRole.organizer, status: AccountStatus.active);
const _other = UserProfile(id: 'other', email: 'other@example.test', fullName: 'Other',
    phone: '', role: UserRole.organizer, status: AccountStatus.active);

class _Auth extends AuthNotifier {
  _Auth() : super(AuthRepository()) { state = const AuthState(profile: _organizer); }
}

class _Events extends EventRepository {
  int cancellations = 0;
  final pending = Completer<void>();
  @override
  Future<void> cancel(String eventId) {
    cancellations++;
    return pending.future;
  }
}

AppEvent _event(EventStatus status, {int registered = 3}) => AppEvent(
  id: 'event', organizerId: 'organizer', title: 'Example event', description: 'Description',
  categoryId: 'category', date: DateTime(2030, 1, 2),
  startTime: DateTime(2030, 1, 2, 10), endTime: DateTime(2030, 1, 2, 12),
  venue: 'Hall', capacity: 10, registrationCount: registered, checkedInCount: 1, status: status,
);

Widget _app(_Auth auth, _Events repo, AppEvent event) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => auth),
    eventRepositoryProvider.overrideWithValue(repo),
    eventDetailProvider.overrideWith((ref, id) async => event),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const EventManageScreen(eventId: 'event')),
);

EPListTile _action(WidgetTester tester, String title) => tester.widget<EPListTile>(
  find.byWidgetPredicate((w) => w is EPListTile && w.title == title),
);

void main() {
  testWidgets('event management shows counts and retains action eligibility', (tester) async {
    await tester.pumpWidget(_app(_Auth(), _Events(), _event(EventStatus.approved)));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(_action(tester, 'Edit event').onTap, isNull);
    expect(_action(tester, 'Request additional seats').onTap, isNull);
    expect(_action(tester, 'Share poster').onTap, isNull);
    expect(_action(tester, 'Registrations & attendees').onTap, isNotNull);
    expect(_action(tester, 'Volunteers').onTap, isNotNull);
  });

  testWidgets('changing session while cancel confirmation is open prevents the RPC', (tester) async {
    final auth = _Auth();
    final repo = _Events();
    await tester.pumpWidget(_app(auth, repo, _event(EventStatus.approved)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Cancel event'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel event'));
    // The underlying button remains busy while the confirmation is open.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Cancel this event?'), findsOneWidget);
    auth.updateLocalProfile(_other);
    await tester.pump();
    final confirm = find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel event'));
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.cancellations, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirmed cancellation sends one request and survives disposal', (tester) async {
    final repo = _Events();
    await tester.pumpWidget(_app(_Auth(), repo, _event(EventStatus.approved)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Cancel event'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel event'));
    // The underlying button remains busy while the confirmation is open.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final confirm = find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel event'));
    await tester.tap(confirm);
    await tester.pump();
    expect(repo.cancellations, 1);
    await tester.pumpWidget(const SizedBox());
    repo.pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
