import 'dart:async';

import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_notification.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/notification_repository.dart';
import 'package:eventpulse/screens/common/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _user = UserProfile(id: 'u1', email: 'u1@example.test', fullName: 'User',
    phone: '', role: UserRole.attendee, status: AccountStatus.active);
const _other = UserProfile(id: 'u2', email: 'u2@example.test', fullName: 'Other',
    phone: '', role: UserRole.attendee, status: AccountStatus.active);
const _unread = AppNotification(id: 'n1', userId: 'u1', type: NotificationType.general,
    title: 'Unread update', body: 'New information', relatedEventId: 'event');

class _Auth extends AuthNotifier {
  _Auth() : super(AuthRepository()) { state = const AuthState(profile: _user); }
}

class _Notifications extends NotificationRepository {
  final markReadResult = Completer<void>();
  final markAllResult = Completer<void>();
  int readCalls = 0;
  int allCalls = 0;

  @override
  Future<void> markRead(String notificationId) {
    readCalls++;
    return markReadResult.future;
  }

  @override
  Future<void> markAllRead(String userId) {
    allCalls++;
    return markAllResult.future;
  }
}

GoRouter _router() => GoRouter(initialLocation: '/notifications', routes: [
  GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
  GoRoute(path: '/event/:id', builder: (_, __) => const Scaffold(body: Text('Event details'))),
]);

Widget _app(_Auth auth, _Notifications repo, GoRouter router) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => auth),
    notificationRepositoryProvider.overrideWithValue(repo),
    notificationsProvider.overrideWith((ref) => Stream.value([_unread])),
  ],
  child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
);

void main() {
  testWidgets('notification tabs show all or only unread records', (tester) async {
    const rows = [
      AppNotification(id: 'n1', userId: 'u1', type: NotificationType.general, title: 'Unread update', body: 'New information'),
      AppNotification(id: 'n2', userId: 'u1', type: NotificationType.general, title: 'Read update', body: 'Older information', isRead: true),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [notificationsProvider.overrideWith((ref) => Stream.value(rows))],
      child: MaterialApp(theme: AppTheme.light, home: const NotificationsScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Unread update'), findsOneWidget);
    expect(find.text('Read update'), findsOneWidget);
    await tester.tap(find.text('Unread · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Unread update'), findsOneWidget);
    expect(find.text('Read update'), findsNothing);
  });

  testWidgets('notifications are grouped by local calendar day', (tester) async {
    final now = DateTime.now();
    final rows = [
      AppNotification(id: 'today', userId: 'u1', type: NotificationType.general,
          title: 'Today update', body: 'New', createdAt: DateTime(now.year, now.month, now.day)),
      AppNotification(id: 'older', userId: 'u1', type: NotificationType.general,
          title: 'Older update', body: 'Old', createdAt: DateTime(now.year, now.month, now.day - 1, 12)),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [notificationsProvider.overrideWith((ref) => Stream.value(rows))],
      child: MaterialApp(theme: AppTheme.light, home: const NotificationsScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);
    expect(tester.getTopLeft(find.text('TODAY')).dy, lessThan(tester.getTopLeft(find.text('EARLIER')).dy));
    expect(find.text('Yesterday'), findsOneWidget);
  });

  testWidgets('repeated notification taps issue one mark-read and navigate on success', (tester) async {
    final auth = _Auth();
    final repo = _Notifications();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(_app(auth, repo, router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unread update'));
    await tester.tap(find.text('Unread update'));
    expect(repo.readCalls, 1);
    repo.markReadResult.complete();
    await tester.pumpAndSettle();
    expect(find.text('Event details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a session change during mark-read prevents stale navigation', (tester) async {
    final auth = _Auth();
    final repo = _Notifications();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(_app(auth, repo, router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unread update'));
    auth.updateLocalProfile(_other);
    await tester.pump();
    repo.markReadResult.complete();
    await tester.pumpAndSettle();
    expect(find.text('Event details'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mark-all blocks repeated requests and survives disposal', (tester) async {
    final auth = _Auth();
    final repo = _Notifications();
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(_app(auth, repo, router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark all read'));
    await tester.tap(find.text('Mark all read'));
    expect(repo.allCalls, 1);
    await tester.pumpWidget(const SizedBox());
    repo.markAllResult.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
