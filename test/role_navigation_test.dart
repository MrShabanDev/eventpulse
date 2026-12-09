import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/app_notification.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/models/volunteer_assignment.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/routing/app_routes.dart';
import 'package:eventpulse/screens/shells/role_shell.dart';
import 'package:eventpulse/widgets/ep/ep_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _TestAuth extends AuthNotifier {
  _TestAuth(UserProfile user) : super(AuthRepository()) {
    state = AuthState(profile: user);
  }
}

void main() {
  testWidgets('organizer dashboard and event assignments remain reachable from the same dock', (tester) async {
    const user = UserProfile(id: 'o', email: 'organizer@example.test', fullName: 'Organizer', phone: '123', role: UserRole.organizer, status: AccountStatus.active);
    final router = GoRouter(initialLocation: AppRoutes.home, routes: [GoRoute(path: AppRoutes.home, builder: (_, __) => const RoleShell())]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _TestAuth(user)),
        myEventsProvider.overrideWith((ref) async => <AppEvent>[]),
        approvedEventsProvider.overrideWith((ref) async => <AppEvent>[]),
        categoriesProvider.overrideWith((ref) async => <Category>[]),
        myAssignmentsProvider.overrideWith((ref) async => <VolunteerAssignment>[]),
        notificationsProvider.overrideWith((ref) => Stream.value(<AppNotification>[])),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No events yet'), findsOneWidget);
    expect(tester.widget<EPBottomNav>(find.byType(EPBottomNav)).currentIndex, 3);

    await tester.tap(find.descendant(of: find.byType(EPBottomNav), matching: find.text('Profile')));
    await tester.pumpAndSettle();
    expect(find.text('My events'), findsOneWidget);
    expect(find.text('Assigned events'), findsOneWidget);

    await tester.ensureVisible(find.text('Assigned events'));
    await tester.tap(find.text('Assigned events'));
    await tester.pumpAndSettle();
    expect(find.text('No assigned events'), findsOneWidget);
    expect(tester.widget<EPBottomNav>(find.byType(EPBottomNav)).currentIndex, 3);

    await tester.tap(find.descendant(of: find.byType(EPBottomNav), matching: find.text('Profile')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('My events'));
    await tester.tap(find.text('My events'));
    await tester.pumpAndSettle();
    expect(find.text('No events yet'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(EPBottomNav), matching: find.text('Discover')));
    await tester.pumpAndSettle();
    expect(tester.widget<EPBottomNav>(find.byType(EPBottomNav)).currentIndex, 0);
  });
}
