import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/routing/app_router.dart';
import 'package:eventpulse/routing/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _user = UserProfile(
  id: 'user',
  email: 'attendee@example.test',
  fullName: 'Test Attendee',
  phone: '12345',
  role: UserRole.attendee,
  status: AccountStatus.active,
);
final _event = AppEvent(
  id: 'event',
  organizerId: 'organizer',
  title: 'Test event',
  description: 'Synthetic event for route animation.',
  categoryId: 'technology',
  date: DateTime(2030, 12, 14),
  startTime: DateTime(2030, 12, 14, 10),
  endTime: DateTime(2030, 12, 14, 12),
  venue: 'Main Hall',
  capacity: 100,
  status: EventStatus.approved,
);

void main() {
  Future<void> openProductionTarget(
    WidgetTester tester, {
    required String routePattern,
    required String destination,
    bool reduced = false,
  }) async {
    // Reuse the actual application's pageBuilder. A tiny test-only router
    // avoids configuring or contacting a backend just to exercise motion.
    final production = AppRouter.create(
      isAuthenticated: () => true,
      currentRole: () => UserRole.attendee,
    );
    final target = production.configuration.routes
        .whereType<GoRoute>()
        .singleWhere((route) => route.path == routePattern);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push(destination),
                child: const Text('Open target'),
              ),
            ),
          ),
        ),
        target,
      ],
    );
    addTearDown(production.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) => _user),
          approvedEventsProvider.overrideWith((ref) async => [_event]),
          categoriesProvider.overrideWith(
            (ref) async => const [
              Category(id: 'technology', name: 'Technology'),
            ],
          ),
          eventDetailProvider.overrideWith((ref, id) async => _event),
          registrationTicketProvider.overrideWith((ref, key) async => null),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open target'));
    await tester.pump();
    // GoRouter schedules the pushed page on the following frame.
    await tester.pump(const Duration(milliseconds: 1));
  }

  for (final target in <({String name, String pattern, String destination})>[
    (name: 'search', pattern: AppRoutes.search, destination: AppRoutes.search),
    (
      name: 'registration',
      pattern: AppRoutes.registerEvent,
      destination: AppRoutes.registerEventPath('event'),
    ),
  ]) {
    testWidgets(
      '${target.name} uses the production fade and slide transition',
      (tester) async {
        await openProductionTarget(
          tester,
          routePattern: target.pattern,
          destination: target.destination,
        );
        final fade = find.byKey(const ValueKey('target-route-fade'));
        final slide = find.byKey(const ValueKey('target-route-slide'));
        expect(fade, findsOneWidget);
        expect(slide, findsOneWidget);
        final firstOpacity = tester.widget<FadeTransition>(fade).opacity.value;
        final firstOffset = tester
            .widget<SlideTransition>(slide)
            .position
            .value
            .dy;
        await tester.pump(const Duration(milliseconds: 190));
        final midOpacity = tester.widget<FadeTransition>(fade).opacity.value;
        final midOffset = tester
            .widget<SlideTransition>(slide)
            .position
            .value
            .dy;
        await tester.pump(const Duration(milliseconds: 500));
        expect(firstOpacity, lessThan(midOpacity));
        expect(midOpacity, lessThan(1));
        expect(firstOffset, greaterThan(midOffset));
        expect(
          tester.widget<FadeTransition>(fade).opacity.value,
          closeTo(1, 0.001),
        );
        expect(
          tester.widget<SlideTransition>(slide).position.value.dy,
          closeTo(0, 0.001),
        );
      },
    );

    testWidgets('${target.name} route is immediate with reduced motion', (
      tester,
    ) async {
      await openProductionTarget(
        tester,
        routePattern: target.pattern,
        destination: target.destination,
        reduced: true,
      );
      await tester.pump();
      final fade = tester.widget<FadeTransition>(
        find.byKey(const ValueKey('target-route-fade')),
      );
      final slide = tester.widget<SlideTransition>(
        find.byKey(const ValueKey('target-route-slide')),
      );
      expect(fade.opacity.value, closeTo(1, 0.001));
      expect(slide.position.value.dy, closeTo(0, 0.001));
    });
  }
}
