import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/widgets/common/app_button.dart';
import 'package:eventpulse/widgets/common/custom_bottom_navigation_bar.dart';
import 'package:eventpulse/widgets/common/empty_state.dart';
import 'package:eventpulse/widgets/common/event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('AppButton renders label and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _host(AppButton(label: 'Save', onPressed: () => tapped = true)),
    );
    expect(find.text('Save'), findsOneWidget);
    await tester.tap(find.text('Save'));
    expect(tapped, isTrue);
  });

  testWidgets('AppButton shows loading state and disables tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _host(
        AppButton(
          label: 'Save',
          isLoading: true,
          onPressed: () => tapped = true,
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    await tester.tap(find.byType(AppButton));
    expect(tapped, isFalse);
  });

  testWidgets('EmptyState renders title and message', (tester) async {
    await tester.pumpWidget(
      _host(
        const EmptyState(title: 'Nothing here', message: 'Try again later'),
      ),
    );
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Try again later'), findsOneWidget);
  });

  testWidgets('CustomBottomNavigationBar highlights the active tab', (
    tester,
  ) async {
    var selected = -1;
    await tester.pumpWidget(
      _host(
        CustomBottomNavigationBar(
          currentIndex: 1,
          onTap: (i) => selected = i,
          items: const [
            CustomBottomNavItem(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: 'Home',
            ),
            CustomBottomNavItem(
              icon: Icons.person_outline,
              selectedIcon: Icons.person_rounded,
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    await tester.tap(find.text('Home'));
    expect(selected, 0);
  });

  testWidgets('EventCard renders event details', (tester) async {
    final event = AppEvent(
      id: 'e1',
      organizerId: 'o1',
      title: 'Tech Conference',
      description: 'Desc',
      categoryId: 'c1',
      date: DateTime(2026, 12, 20),
      startTime: DateTime(2026, 12, 20, 10),
      endTime: DateTime(2026, 12, 20, 12),
      venue: 'Hall A',
      capacity: 100,
      status: EventStatus.approved,
      registrationCount: 90,
      categoryName: 'Conference',
    );
    await tester.pumpWidget(_host(EventCard(event: event, onTap: () {})));
    expect(find.text('Tech Conference'), findsOneWidget);
    expect(find.text('Conference'), findsOneWidget);
    expect(find.text('10 seats left'), findsOneWidget);
  });
}
