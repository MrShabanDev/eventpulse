import 'package:eventpulse/core/services/onboarding_service.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/routing/app_routes.dart';
import 'package:eventpulse/screens/auth/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('onboarding completion is persisted locally', () async {
    SharedPreferences.setMockInitialValues({});
    final service = OnboardingService();
    expect(await service.hasSeenOnboarding(), isFalse);
    await service.complete();
    expect(await service.hasSeenOnboarding(), isTrue);
  });

  testWidgets('skip saves completion and opens welcome', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final router = GoRouter(initialLocation: AppRoutes.onboarding, routes: [
      GoRoute(path: AppRoutes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: AppRoutes.welcome, builder: (_, __) => const Scaffold(body: Text('Welcome page'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome page'), findsOneWidget);
    expect(await OnboardingService().hasSeenOnboarding(), isTrue);
  });
}
