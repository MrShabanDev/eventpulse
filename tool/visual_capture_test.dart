// Offline widget-rendering samples for manual comparison with the supplied UI
// boards. These are not device screenshots or production acceptance goldens.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eventpulse/core/theme/app_colors.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/app_notification.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/event_report.dart';
import 'package:eventpulse/models/seat_request.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/screens/admin/admin_reports_screen.dart';
import 'package:eventpulse/screens/attendee/ticket_detail_screen.dart';
import 'package:eventpulse/screens/auth/onboarding_screen.dart';
import 'package:eventpulse/screens/organizer/create_event_screen.dart';
import 'package:eventpulse/screens/organizer/event_manage_screen.dart';
import 'package:eventpulse/screens/shells/role_shell.dart';
import 'package:eventpulse/screens/volunteer/scanner_screen.dart';
import 'package:eventpulse/widgets/common/qr_ticket_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _PreviewAuth extends AuthNotifier {
  _PreviewAuth(UserRole role) : super(AuthRepository()) {
    state = AuthState(profile: UserProfile(
      id: 'sample-user', email: 'sample@example.test', fullName: 'Ayesha Malik',
      phone: '000', role: role, status: AccountStatus.active,
    ));
  }
}

final _event = AppEvent(
  id: 'sample-event', organizerId: 'sample-user', title: 'Tech Fest 2026',
  description: 'A full day of talks, project showcases and hands-on demos.',
  categoryId: 'technology', date: DateTime(2030, 12, 14),
  startTime: DateTime(2030, 12, 14, 10), endTime: DateTime(2030, 12, 14, 16),
  venue: 'Main Auditorium', capacity: 300, registrationCount: 180,
  checkedInCount: 0, categoryName: 'Technology', organizerName: 'Campus team',
  status: EventStatus.approved,
);
final _otherEvent = AppEvent(
  id: 'sample-event-2', organizerId: 'sample-user', title: 'Spring Career Fair',
  description: 'Meet teams from across campus.', categoryId: 'career',
  date: DateTime(2030, 12, 16), startTime: DateTime(2030, 12, 16, 10),
  endTime: DateTime(2030, 12, 16, 14), venue: 'Student Center Hall',
  capacity: 200, status: EventStatus.approved,
);
const _categories = [
  Category(id: 'technology', name: 'Technology'),
  Category(id: 'career', name: 'Career'),
  Category(id: 'music', name: 'Music'),
];
final _tickets = [
  Ticket(id: 'ticket-1', registrationId: 'registration-1', eventId: 'sample-event',
      ticketCode: 'EP-0123456789ABCDEF0123456789ABCDEF', status: TicketStatus.valid,
      eventTitle: 'Tech Fest 2026', eventVenue: 'Main Auditorium', eventDate: DateTime(2030, 12, 14),
      eventStartTime: DateTime(2030, 12, 14, 10), eventEndTime: DateTime(2030, 12, 14, 16)),
  Ticket(id: 'ticket-2', registrationId: 'registration-2', eventId: 'sample-event-2',
      ticketCode: 'SAMPLE-ONLY-2', status: TicketStatus.valid, eventDate: DateTime(2030, 12, 16)),
];
final _notifications = [
  AppNotification(id: 'notice-1', userId: 'sample-user', type: NotificationType.registrationConfirmed,
      title: 'Registration confirmed', body: 'Your ticket for Tech Fest 2026 is ready.',
      createdAt: DateTime.now().subtract(const Duration(minutes: 10))),
  AppNotification(id: 'notice-2', userId: 'sample-user', type: NotificationType.eventCancelled,
      title: 'Event cancelled', body: 'Poetry Night was cancelled. Your ticket is no longer valid.',
      createdAt: DateTime.now().subtract(const Duration(hours: 2))),
  AppNotification(id: 'notice-3', userId: 'sample-user', type: NotificationType.eventUpdated,
      title: 'Venue updated', body: 'Spring Career Fair moved to Main Auditorium, Block C.',
      isRead: true, createdAt: DateTime.now().subtract(const Duration(days: 1))),
];
final _reports = [
  EventReport(id: 'report-1', eventId: 'sample-event', reportedBy: 'sample-user',
      reason: 'Misleading details', comment: 'Please review the event details.',
      status: ReportStatus.open, eventTitle: 'Campus Music Evening', reporterName: 'A user',
      createdAt: DateTime.now().subtract(const Duration(hours: 2))),
];
const _seatRequests = [
  SeatRequest(id: 'seat-1', eventId: 'sample-event', organizerId: 'sample-user',
      quantity: 25, reason: 'Additional interest', status: SeatRequestStatus.pending),
  SeatRequest(id: 'seat-2', eventId: 'sample-event-2', organizerId: 'sample-user',
      quantity: 15, reason: 'More room', status: SeatRequestStatus.pending),
];
const _captureKey = Key('visual-capture');

Widget _sample(Widget screen, UserRole role) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => _PreviewAuth(role)),
    approvedEventsProvider.overrideWith((ref) async => [_event, _otherEvent]),
    eventDetailProvider.overrideWith((ref, id) async => _event),
    categoriesProvider.overrideWith((ref) async => _categories),
    myTicketsProvider.overrideWith((ref) async => _tickets),
    myTicketDetailProvider.overrideWith((ref, key) async {
      if (key.userId != 'sample-user') return null;
      for (final ticket in _tickets) {
        if (ticket.id == key.ticketId) return ticket;
      }
      return null;
    }),
    notificationsProvider.overrideWith((ref) => Stream.value(_notifications)),
    pendingReviewProvider.overrideWith((ref) async => List.filled(5, _event)),
    pendingSeatRequestsProvider.overrideWith((ref) async => _seatRequests),
    openReportsProvider.overrideWith((ref) async => _reports),
  ],
  child: RepaintBoundary(
    key: _captureKey,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        // Simulate available safe-area space, not the operating-system chrome.
        data: MediaQuery.of(context).copyWith(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          viewPadding: const EdgeInsets.only(top: 24, bottom: 12),
          disableAnimations: true,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
          child: child!,
        ),
      ),
      home: screen,
    ),
  ),
);

Future<void> _capture(WidgetTester tester, String name, Widget screen, UserRole role,
    {bool openNotifications = false}) async {
  final originalShadows = debugDisableShadows;
  debugDisableShadows = false;
  try {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_sample(screen, role));
    await tester.pumpAndSettle();
    if (openNotifications) {
      await tester.tap(find.text('Notifications').last);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    if (name == '04-ticket') {
      expect(find.byType(QrTicketView), findsOneWidget);
      expect(find.text('Valid · Not checked in'), findsOneWidget);
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_captureKey));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = Directory('build/design-captures');
      await directory.create(recursive: true);
      await File('${directory.path}/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  } finally {
    debugDisableShadows = originalShadows;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('DMSans')..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await font.load();
    await icons.load();
  });

  testWidgets('batch 1: discover', (tester) =>
      _capture(tester, '02-discover', const RoleShell(), UserRole.attendee));
  testWidgets('batch 1: QR ticket', (tester) =>
      _capture(tester, '04-ticket', const TicketDetailScreen(ticketId: 'ticket-1'), UserRole.attendee));
  testWidgets('batch 2: notifications', (tester) =>
      _capture(tester, '19-notifications', const RoleShell(), UserRole.attendee, openNotifications: true));
  testWidgets('batch 3: onboarding', (tester) =>
      _capture(tester, '21-onboarding', const OnboardingScreen(), UserRole.attendee));
  testWidgets('batch 4: event creation', (tester) =>
      _capture(tester, '38-create-event', const CreateEventScreen(), UserRole.organizer));
  testWidgets('batch 5: event management', (tester) =>
      _capture(tester, '41-event-manage', const EventManageScreen(eventId: 'sample-event'), UserRole.organizer));
  testWidgets('batch 6: camera permission', (tester) =>
      _capture(tester, '53-camera-permission', const ScannerScreen(eventId: 'sample-event'), UserRole.volunteer));
  testWidgets('batch 7: administrator dashboard', (tester) =>
      _capture(tester, '61-admin-dashboard', const RoleShell(), UserRole.admin));
  testWidgets('batch 8: reported events', (tester) =>
      _capture(tester, '71-reported-events', const AdminReportsScreen(), UserRole.admin));
}
