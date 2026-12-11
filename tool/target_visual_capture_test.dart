// Synthetic, offline 06–10 captures. These are not installed-device or
// backend acceptance screenshots. The five Drive references are not rendered
// by this test, and sample identities and events never reach a real service.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eventpulse/core/theme/app_colors.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/screens/attendee/event_details_screen.dart';
import 'package:eventpulse/screens/attendee/event_full_screen.dart';
import 'package:eventpulse/screens/attendee/registration_screen.dart';
import 'package:eventpulse/screens/attendee/search_screen.dart';
import 'package:eventpulse/widgets/ep/ep.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _PreviewAuth extends AuthNotifier {
  _PreviewAuth() : super(AuthRepository()) {
    state = const AuthState(
      profile: UserProfile(
        id: 'sample-user',
        email: 'ayesha@example.test',
        fullName: 'Ayesha Malik',
        phone: '+92 321 4567890',
        university: 'University of the Punjab',
        department: 'Computer Science',
        role: UserRole.attendee,
        status: AccountStatus.active,
      ),
    );
  }
}

AppEvent _event({
  String id = 'sample-event',
  String title = 'Tech Fest 2030',
  String venue = 'Main Auditorium',
  String category = 'Technology',
  int day = 14,
  int registered = 180,
}) => AppEvent(
  id: id,
  organizerId: 'sample-organizer',
  title: title,
  description: 'A full day of talks, project showcases and hands-on demos.',
  categoryId: category,
  categoryName: category,
  organizerName: 'Computer Science Society',
  date: DateTime(2030, 12, day),
  startTime: DateTime(2030, 12, day, 10),
  endTime: DateTime(2030, 12, day, 13),
  venue: venue,
  capacity: 300,
  registrationCount: registered,
  status: EventStatus.approved,
);

final _normalEvent = _event();
final _fullEvent = _event(id: 'full-event', registered: 300);
final _results = [
  _normalEvent,
  _event(
    id: 'event-2',
    title: 'Tech Coding Marathon',
    venue: 'CS Lab 3',
    category: 'Workshop',
    day: 20,
  ),
  _event(
    id: 'event-3',
    title: 'Robotics Tech Talk',
    venue: 'Block B Hall',
    day: 22,
  ),
];
const _categories = [
  Category(id: 'Technology', name: 'Technology'),
  Category(id: 'Career', name: 'Career'),
  Category(id: 'Music', name: 'Music'),
];
const _ticket = Ticket(
  id: 'sample-ticket',
  registrationId: 'sample-registration',
  eventId: 'sample-event',
  ticketCode: 'SYNTHETIC-ONLY',
  status: TicketStatus.valid,
);
const _captureKey = Key('target-visual-capture');

Widget _sample(
  Widget screen, {
  String query = '',
  bool empty = false,
  bool existing = false,
}) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => _PreviewAuth()),
    searchQueryProvider.overrideWith((ref) => query),
    approvedEventsProvider.overrideWith((ref) async {
      if (empty) return [];
      final search = ref.watch(searchQueryProvider).toLowerCase().trim();
      return _results
          .where(
            (event) =>
                search.isEmpty ||
                event.title.toLowerCase().contains(search) ||
                event.description.toLowerCase().contains(search) ||
                event.venue.toLowerCase().contains(search),
          )
          .toList();
    }),
    categoriesProvider.overrideWith((ref) async => _categories),
    eventDetailProvider.overrideWith(
      (ref, id) async => id == 'full-event' ? _fullEvent : _normalEvent,
    ),
    myTicketsProvider.overrideWith((ref) async => const []),
    registrationTicketProvider.overrideWith(
      (ref, key) async => existing ? _ticket : null,
    ),
  ],
  child: RepaintBoundary(
    key: _captureKey,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          viewPadding: const EdgeInsets.only(top: 24, bottom: 12),
          disableAnimations: true,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.backgroundGradient,
          ),
          child: child!,
        ),
      ),
      home: screen,
    ),
  ),
);

Future<void> _capture(
  WidgetTester tester,
  String name,
  Widget screen, {
  String query = '',
  bool empty = false,
  bool existing = false,
}) async {
  final originalShadows = debugDisableShadows;
  debugDisableShadows = false;
  try {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _sample(screen, query: query, empty: empty, existing: existing),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // A rendered PNG alone does not prove the intended state is visible.
    switch (name) {
      case '06-search':
        expect(find.textContaining('3 events found'), findsOneWidget);
      case '07-no-results':
        expect(find.text('No events match'), findsOneWidget);
      case '08-event-full':
        expect(find.byType(EventFullScreen), findsOneWidget);
        expect(find.text('Tech Fest 2030'), findsOneWidget);
        final closed = find.widgetWithText(
          EPPrimaryButton,
          'Registration closed',
        );
        expect(closed, findsOneWidget);
        expect(tester.getSize(closed).height, lessThan(120));
      case '09-registration-review':
        expect(find.text('Review registration'), findsOneWidget);
        expect(find.text('Ayesha Malik'), findsOneWidget);
      case '10-already-registered':
        expect(find.text("You're already registered"), findsOneWidget);
        expect(find.text('View my ticket'), findsOneWidget);
      default:
        throw StateError('Unknown capture: $name');
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_captureKey),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = Directory('build/target-captures');
      await directory.create(recursive: true);
      await File(
        '${directory.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  } finally {
    debugDisableShadows = originalShadows;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('DMSans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await font.load();
    await icons.load();
  });

  testWidgets(
    '06 search',
    (tester) => _capture(
      tester,
      '06-search',
      const SearchScreen(autofocus: false),
      query: 'tech',
    ),
  );
  testWidgets(
    '07 no results',
    (tester) => _capture(
      tester,
      '07-no-results',
      const SearchScreen(autofocus: false),
      query: 'quantum',
      empty: true,
    ),
  );
  testWidgets(
    '08 event full',
    (tester) => _capture(
      tester,
      '08-event-full',
      const EventDetailsScreen(eventId: 'full-event'),
    ),
  );
  testWidgets(
    '09 registration review',
    (tester) => _capture(
      tester,
      '09-registration-review',
      const RegistrationScreen(eventId: 'sample-event'),
    ),
  );
  testWidgets(
    '10 already registered',
    (tester) => _capture(
      tester,
      '10-already-registered',
      const RegistrationScreen(eventId: 'sample-event'),
      existing: true,
    ),
  );
}
