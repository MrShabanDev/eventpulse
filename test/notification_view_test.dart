import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_notification.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/screens/common/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
