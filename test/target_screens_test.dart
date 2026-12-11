import 'dart:async';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:eventpulse/core/services/connectivity_service.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/registration_repository.dart';
import 'package:eventpulse/routing/app_routes.dart';
import 'package:eventpulse/screens/attendee/event_details_screen.dart';
import 'package:eventpulse/screens/attendee/event_full_screen.dart';
import 'package:eventpulse/screens/attendee/registration_screen.dart';
import 'package:eventpulse/screens/attendee/search_screen.dart';
import 'package:eventpulse/screens/attendee/ticket_detail_screen.dart';
import 'package:eventpulse/screens/attendee/widgets/premium_target_widgets.dart';
import 'package:eventpulse/widgets/common/poster_image.dart';
import 'package:eventpulse/widgets/common/qr_ticket_view.dart';
import 'package:eventpulse/widgets/ep/ep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _user = UserProfile(
  id: 'user-1',
  email: 'one@example.test',
  fullName: 'First Attendee',
  phone: '12345',
  university: 'Example University',
  department: 'Computing',
  role: UserRole.attendee,
  status: AccountStatus.active,
);
const _secondUser = UserProfile(
  id: 'user-2',
  email: 'two@example.test',
  fullName: 'Second Attendee',
  phone: '67890',
  role: UserRole.attendee,
  status: AccountStatus.active,
);

class _TestAuth extends AuthNotifier {
  _TestAuth() : super(AuthRepository()) {
    state = const AuthState(profile: _user);
  }

  void changeUser(UserProfile profile) => state = AuthState(profile: profile);
}

class _Online extends ConnectivityService {
  _Online() : super(Connectivity());
  @override
  Future<bool> get isOnline async => true;
}

class _RegistrationRepo extends RegistrationRepository {
  Ticket? existing;
  Completer<Ticket?>? secondUserTicket;
  bool failLookup = false;
  Ticket? detail;
  Completer<Ticket?>? secondUserDetail;
  bool failDetailLookup = false;
  final detailLookups = <({String ticketId, String userId})>[];
  int registrations = 0;

  @override
  Future<Ticket?> myTicketById(String ticketId, String attendeeId) async {
    detailLookups.add((ticketId: ticketId, userId: attendeeId));
    if (failDetailLookup) throw StateError('Ticket lookup failed');
    if (attendeeId == _secondUser.id && secondUserDetail != null) {
      return secondUserDetail!.future;
    }
    return detail;
  }

  @override
  Future<Ticket?> existingTicket(String eventId, String attendeeId) async {
    if (failLookup) throw StateError('Registration lookup failed');
    if (attendeeId == _secondUser.id && secondUserTicket != null) {
      return secondUserTicket!.future;
    }
    return existing;
  }

  @override
  Future<Ticket> registerForEvent(String eventId) async {
    registrations++;
    return _ticket;
  }
}

final _event = AppEvent(
  id: 'event-1',
  organizerId: 'organizer',
  title: 'Tech Fest 2030',
  description: 'A useful event description.',
  categoryId: 'tech',
  categoryName: 'Technology',
  organizerName: 'Computer Science Society',
  date: DateTime(2030, 12, 14),
  startTime: DateTime(2030, 12, 14, 10),
  endTime: DateTime(2030, 12, 14, 13),
  venue: 'Main Auditorium',
  capacity: 300,
  registrationCount: 180,
  status: EventStatus.approved,
);
final _fullEvent = AppEvent(
  id: 'event-full',
  organizerId: 'organizer',
  title: 'Full Tech Fest',
  description: 'A useful event description.',
  categoryId: 'tech',
  categoryName: 'Technology',
  organizerName: 'Computer Science Society',
  date: DateTime(2030, 12, 14),
  startTime: DateTime(2030, 12, 14, 10),
  endTime: DateTime(2030, 12, 14, 13),
  venue: 'Main Auditorium',
  capacity: 300,
  registrationCount: 300,
  status: EventStatus.approved,
);
const _ticket = Ticket(
  id: 'ticket-1',
  registrationId: 'registration-1',
  eventId: 'event-1',
  ticketCode: 'opaque-ticket-code',
  status: TicketStatus.valid,
);
const _categories = [
  Category(id: 'tech', name: 'Technology'),
  Category(id: 'career', name: 'Career'),
];

GoRouter _router(String initial, {bool realTicketDetail = false}) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (_, __) => const Scaffold(body: Text('Home destination')),
    ),
    GoRoute(
      path: AppRoutes.search,
      builder: (_, __) => const SearchScreen(autofocus: false),
    ),
    GoRoute(
      path: AppRoutes.eventDetails,
      builder: (_, state) =>
          EventDetailsScreen(eventId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: AppRoutes.registerEvent,
      builder: (_, state) =>
          RegistrationScreen(eventId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: AppRoutes.ticketDetail,
      builder: (_, state) => realTicketDetail
          ? TicketDetailScreen(ticketId: state.pathParameters['id']!)
          : const Scaffold(body: Text('Ticket destination')),
    ),
    GoRoute(
      path: AppRoutes.registrationSuccess,
      builder: (_, __) => const Scaffold(body: Text('Success destination')),
    ),
  ],
);

Widget _app({
  required GoRouter router,
  required _TestAuth auth,
  required _RegistrationRepo registrations,
  double textScale = 1,
}) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => auth),
    registrationRepositoryProvider.overrideWithValue(registrations),
    connectivityServiceProvider.overrideWithValue(_Online()),
    categoriesProvider.overrideWith((ref) async => _categories),
    approvedEventsProvider.overrideWith((ref) async {
      final query = ref.watch(searchQueryProvider).toLowerCase();
      final category = ref.watch(selectedCategoryProvider);
      return [_event].where((event) {
        final matchesQuery =
            query.isEmpty ||
            event.title.toLowerCase().contains(query) ||
            event.venue.toLowerCase().contains(query);
        return matchesQuery &&
            (category == null || event.categoryId == category);
      }).toList();
    }),
    eventDetailProvider.overrideWith(
      (ref, id) async => id == _fullEvent.id ? _fullEvent : _event,
    ),
    myTicketsProvider.overrideWith((ref) async => const []),
  ],
  child: MaterialApp.router(
    theme: AppTheme.light,
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: true,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
  ),
);

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  testWidgets('06 search filters real provider data and opens an event', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.search);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: _RegistrationRepo(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tech');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 event found'), findsOneWidget);
    expect(find.text('Tech Fest 2030'), findsOneWidget);
    await tester.tap(find.widgetWithText(EPChip, 'Technology'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EPChip>(find.widgetWithText(EPChip, 'Technology')).selected,
      isTrue,
    );
    await tester.tap(find.text('Tech Fest 2030'));
    await tester.pumpAndSettle();
    expect(find.text('About this event'), findsOneWidget);
  });

  testWidgets(
    '07 empty search clears and suggested categories are functional',
    (tester) async {
      await setPhoneSize(tester);
      final router = _router(AppRoutes.search);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(
          router: router,
          auth: _TestAuth(),
          registrations: _RegistrationRepo(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'quantum');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pumpAndSettle();
      expect(find.text('No events match'), findsOneWidget);
      expect(find.textContaining('0 events found'), findsOneWidget);
      await tester.ensureVisible(find.text('Clear search').last);
      await tester.tap(find.text('Clear search').last);
      await tester.pumpAndSettle();
      expect(find.text('Tech Fest 2030'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'quantum');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(EPChip, 'Technology'));
      await tester.pumpAndSettle();
      expect(find.text('Tech Fest 2030'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    },
  );

  testWidgets('06 and 07 remain usable at 320 pixels with large text', (
    tester,
  ) async {
    await setPhoneSize(tester);
    tester.view.physicalSize = const Size(320, 640);
    final router = _router(AppRoutes.search);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: _RegistrationRepo(),
        textScale: 1.5,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tech Fest 2030'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'quantum');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Browse all events'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No events match'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('07 browse all returns to Discover', (tester) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.search);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: _RegistrationRepo(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'quantum');
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Browse all events'));
    await tester.tap(find.text('Browse all events'));
    await tester.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
  });

  testWidgets('08 full event shows a disabled registration action', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.eventDetailsPath(_fullEvent.id));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: _RegistrationRepo(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Full Tech Fest'), findsOneWidget);
    expect(find.text('0 spots left'), findsOneWidget);
    expect(find.text('300 of 300 registered'), findsOneWidget);
    final actionFinder = find.widgetWithText(
      EPPrimaryButton,
      'Registration closed',
    );
    final action = tester.widget<EPPrimaryButton>(actionFinder);
    expect(action.onPressed, isNull);
    final foreground = action.disabledForegroundColor!.computeLuminance();
    final background = action.disabledBackgroundColor!.computeLuminance();
    expect((background + 0.05) / (foreground + 0.05), greaterThan(4.5));
    // The sticky action must not grow to fill the page and hide its content.
    expect(tester.getSize(actionFinder).height, lessThan(120));
    expect(tester.getSize(find.byType(EventFullScreen)).height, 844);
    await tester.ensureVisible(find.text('About this event'));
    await tester.pumpAndSettle();
    expect(find.text('A useful event description.'), findsOneWidget);
    expect(find.text('Main Auditorium'), findsOneWidget);
    expect(find.text('Add to calendar'), findsOneWidget);
  });

  testWidgets('08 keeps its disabled action visible on a compact screen', (
    tester,
  ) async {
    await setPhoneSize(tester);
    tester.view.physicalSize = const Size(320, 640);
    final router = _router(AppRoutes.eventDetailsPath(_fullEvent.id));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: _RegistrationRepo(),
        textScale: 1.5,
      ),
    );
    await tester.pumpAndSettle();
    final action = find.widgetWithText(EPPrimaryButton, 'Registration closed');
    expect(action, findsOneWidget);
    expect(tester.getBottomRight(action).dy, lessThanOrEqualTo(640));
    expect(tester.widget<EPPrimaryButton>(action).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('08 retains the event poster when one is supplied', (
    tester,
  ) async {
    await setPhoneSize(tester);
    const poster = 'https://example.test/poster.jpg';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventFullScreen(event: _fullEvent.copyWith(posterUrl: poster)),
      ),
    );
    expect(tester.widget<PosterImage>(find.byType(PosterImage)).url, poster);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('08 keeps an existing registration accessible even when full', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.eventDetailsPath(_fullEvent.id));
    final repo = _RegistrationRepo()
      ..existing = Ticket(
        id: 'full-ticket',
        registrationId: 'full-registration',
        eventId: _fullEvent.id,
        ticketCode: 'opaque-ticket-code',
        status: TicketStatus.used,
      );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: _TestAuth(), registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EventFullScreen), findsNothing);
    await tester.tap(find.text('My registration'));
    await tester.pumpAndSettle();
    expect(find.text("You're already registered"), findsOneWidget);
    expect(find.textContaining('already been checked in'), findsOneWidget);
  });

  testWidgets('08 waits for the new account before choosing its full state', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.eventDetailsPath(_fullEvent.id));
    final auth = _TestAuth();
    final repo = _RegistrationRepo()
      ..existing = Ticket(
        id: 'full-ticket',
        registrationId: 'full-registration',
        eventId: _fullEvent.id,
        ticketCode: 'opaque-ticket-code',
        status: TicketStatus.valid,
      )
      ..secondUserTicket = Completer<Ticket?>();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: auth, registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('My registration'), findsOneWidget);
    auth.changeUser(_secondUser);
    await tester.pump();
    expect(find.text('My registration'), findsNothing);
    expect(find.text('Checking registration…'), findsOneWidget);
    expect(find.byType(EventFullScreen), findsNothing);
    repo.secondUserTicket!.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(EventFullScreen), findsOneWidget);
  });

  testWidgets('08 offers a retry if registration lookup fails', (tester) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.eventDetailsPath(_fullEvent.id));
    final repo = _RegistrationRepo()..failLookup = true;
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: _TestAuth(), registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EventFullScreen), findsNothing);
    expect(find.text('Retry registration check'), findsOneWidget);
    repo.failLookup = false;
    await tester.tap(find.text('Retry registration check'));
    await tester.pumpAndSettle();
    expect(find.byType(EventFullScreen), findsOneWidget);
  });

  testWidgets('08 a direct registration link to a full event stays closed', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.registerEventPath(_fullEvent.id));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: _RegistrationRepo(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EventFullScreen), findsOneWidget);
    expect(find.text('Review registration'), findsNothing);
    expect(
      tester
          .widget<EPPrimaryButton>(
            find.widgetWithText(EPPrimaryButton, 'Registration closed'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    '09 review displays current profile and submits through the repository',
    (tester) async {
      await setPhoneSize(tester);
      final router = _router(AppRoutes.registerEventPath(_event.id));
      final repo = _RegistrationRepo();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(router: router, auth: _TestAuth(), registrations: repo),
      );
      await tester.pumpAndSettle();
      expect(find.text('Review registration'), findsOneWidget);
      expect(find.text('First Attendee'), findsOneWidget);
      expect(find.text('Example University'), findsOneWidget);
      expect(find.text('Computing'), findsOneWidget);
      await tester.ensureVisible(find.text('Confirm registration'));
      await tester.tap(find.text('Confirm registration'));
      await tester.pumpAndSettle();
      expect(repo.registrations, 1);
      expect(find.text('Success destination'), findsOneWidget);
    },
  );

  testWidgets(
    '09 review remains scrollable on a compact screen with large text',
    (tester) async {
      await setPhoneSize(tester);
      tester.view.physicalSize = const Size(320, 640);
      final router = _router(AppRoutes.registerEventPath(_event.id));
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(
          router: router,
          auth: _TestAuth(),
          registrations: _RegistrationRepo(),
          textScale: 1.5,
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Confirm registration'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Confirm registration'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('09 review progress animates to the completed step', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith((ref) => _user),
          eventDetailProvider.overrideWith((ref, id) async => _event),
          registrationTicketProvider.overrideWith((ref, key) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: RegistrationScreen(eventId: _event.id),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final progress = find.byKey(const ValueKey('registration-progress-1'));
    final middle = tester.widget<FractionallySizedBox>(progress).widthFactor!;
    await tester.pump(const Duration(seconds: 1));
    final end = tester.widget<FractionallySizedBox>(progress).widthFactor!;
    expect(middle, greaterThan(0));
    expect(middle, lessThan(1));
    expect(end, closeTo(1, 0.001));
  });

  testWidgets('10 existing registration opens its own ticket', (tester) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.registerEventPath(_event.id));
    final repo = _RegistrationRepo()..existing = _ticket;
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: _TestAuth(), registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.text("You're already registered"), findsOneWidget);
    expect(find.textContaining('Your ticket is ready.'), findsOneWidget);
    expect(
      tester.widget<TargetOrbit>(find.byType(TargetOrbit)).highlighted,
      isTrue,
    );
    await tester.ensureVisible(find.text('View my ticket'));
    await tester.tap(find.text('View my ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Ticket destination'), findsOneWidget);
    expect(repo.registrations, 0);
  });

  testWidgets(
    '10 opens the ticket detail even when the bounded ticket list is empty',
    (tester) async {
      await setPhoneSize(tester);
      final router = _router(
        AppRoutes.registerEventPath(_event.id),
        realTicketDetail: true,
      );
      final repo = _RegistrationRepo()
        ..existing = _ticket
        ..detail = _ticket;
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(router: router, auth: _TestAuth(), registrations: repo),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View my ticket'));
      await tester.tap(find.text('View my ticket'));
      await tester.pumpAndSettle();
      expect(find.byType(QrTicketView), findsOneWidget);
      expect(find.text('Ticket not found.'), findsNothing);
      expect(repo.detailLookups, [(ticketId: _ticket.id, userId: _user.id)]);
      expect(repo.registrations, 0);
    },
  );

  testWidgets(
    'ticket detail hides the previous account while a new lookup loads',
    (tester) async {
      await setPhoneSize(tester);
      final router = _router(
        AppRoutes.ticketDetailPath(_ticket.id),
        realTicketDetail: true,
      );
      final auth = _TestAuth();
      final repo = _RegistrationRepo()
        ..detail = _ticket
        ..secondUserDetail = Completer<Ticket?>();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(router: router, auth: auth, registrations: repo),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QrTicketView), findsOneWidget);
      auth.changeUser(_secondUser);
      await tester.pump();
      expect(find.byType(QrTicketView), findsNothing);
      expect(find.text('Loading ticket…'), findsOneWidget);
      repo.secondUserDetail!.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Ticket not found.'), findsOneWidget);
      expect(find.byType(QrTicketView), findsNothing);
      expect(repo.detailLookups.last, (
        ticketId: _ticket.id,
        userId: _secondUser.id,
      ));
    },
  );

  testWidgets('ticket detail retries an individual lookup after an error', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(
      AppRoutes.ticketDetailPath(_ticket.id),
      realTicketDetail: true,
    );
    final repo = _RegistrationRepo()
      ..detail = _ticket
      ..failDetailLookup = true;
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: _TestAuth(), registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(QrTicketView), findsNothing);
    repo.failDetailLookup = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(QrTicketView), findsOneWidget);
    expect(repo.detailLookups.length, 2);
  });

  testWidgets('10 keeps ticket navigation reachable with large text', (
    tester,
  ) async {
    await setPhoneSize(tester);
    tester.view.physicalSize = const Size(320, 640);
    final router = _router(AppRoutes.registerEventPath(_event.id));
    final repo = _RegistrationRepo()..existing = _ticket;
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(
        router: router,
        auth: _TestAuth(),
        registrations: repo,
        textScale: 1.5,
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('View my ticket'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('View my ticket'));
    await tester.pumpAndSettle();
    expect(find.text('Ticket destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('10 does not describe an invalidated ticket as ready', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.registerEventPath(_event.id));
    final repo = _RegistrationRepo()
      ..existing = const Ticket(
        id: 'invalid-ticket',
        registrationId: 'registration-1',
        eventId: 'event-1',
        ticketCode: 'opaque-ticket-code',
        status: TicketStatus.invalidated,
      );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: _TestAuth(), registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('no longer valid for entry'), findsOneWidget);
    expect(find.textContaining('Your ticket is ready'), findsNothing);
    expect(
      tester.widget<TargetOrbit>(find.byType(TargetOrbit)).highlighted,
      isFalse,
    );
  });

  testWidgets('account switch does not show the previous user ticket', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = _router(AppRoutes.registerEventPath(_event.id));
    final auth = _TestAuth();
    final repo = _RegistrationRepo()
      ..existing = _ticket
      ..secondUserTicket = Completer<Ticket?>();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(router: router, auth: auth, registrations: repo),
    );
    await tester.pumpAndSettle();
    expect(find.text("You're already registered"), findsOneWidget);
    auth.changeUser(_secondUser);
    await tester.pump();
    expect(find.text("You're already registered"), findsNothing);
    repo.secondUserTicket!.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Second Attendee'), findsOneWidget);
    expect(find.text('First Attendee'), findsNothing);
  });

  testWidgets('06–07 expose named search actions and 48px touch targets', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final semantics = tester.ensureSemantics();
    try {
      final router = _router(AppRoutes.search);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(
          router: router,
          auth: _TestAuth(),
          registrations: _RegistrationRepo(),
        ),
      );
      await tester.pumpAndSettle();

      final chip = find.widgetWithText(EPChip, 'Technology');
      expect(tester.getSize(chip).shortestSide, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      final discover = tester
          .getSemantics(find.text('Discover'))
          .getSemanticsData();
      expect(discover.hasFlag(ui.SemanticsFlag.isSelected), isTrue);

      await tester.enterText(find.byType(TextField), 'quantum');
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pumpAndSettle();
      final field = tester
          .getSemantics(find.byType(TextField))
          .getSemanticsData();
      expect(field.hasFlag(ui.SemanticsFlag.isTextField), isTrue);
      expect('${field.label} ${field.hint}', contains('Search'));
      final clear = tester
          .getSemantics(find.byTooltip('Clear search'))
          .getSemanticsData();
      expect('${clear.label} ${clear.tooltip}', contains('Clear search'));
      expect(clear.hasAction(ui.SemanticsAction.tap), isTrue);
      final browse = tester
          .getSemantics(find.text('Browse all events'))
          .getSemanticsData();
      expect(browse.label, contains('Browse all events'));
      expect(browse.hasAction(ui.SemanticsAction.tap), isTrue);
      expect(
        tester
            .getSize(find.widgetWithText(EPPrimaryButton, 'Browse all events'))
            .shortestSide,
        greaterThanOrEqualTo(48),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('08 announces the closed action without a tap action', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final semantics = tester.ensureSemantics();
    try {
      final router = _router(AppRoutes.eventDetailsPath(_fullEvent.id));
      addTearDown(router.dispose);
      await tester.pumpWidget(
        _app(
          router: router,
          auth: _TestAuth(),
          registrations: _RegistrationRepo(),
        ),
      );
      await tester.pumpAndSettle();
      final action = tester
          .getSemantics(find.text('Registration closed'))
          .getSemanticsData();
      expect(action.label, contains('Registration closed'));
      expect(action.hasAction(ui.SemanticsAction.tap), isFalse);
      expect(
        tester
            .getSize(
              find.widgetWithText(EPPrimaryButton, 'Registration closed'),
            )
            .shortestSide,
        greaterThanOrEqualTo(48),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    '09 and 10 announce their primary actions and selected destination',
    (tester) async {
      await setPhoneSize(tester);
      final semantics = tester.ensureSemantics();
      try {
        final router = _router(AppRoutes.registerEventPath(_event.id));
        final repo = _RegistrationRepo();
        addTearDown(router.dispose);
        await tester.pumpWidget(
          _app(router: router, auth: _TestAuth(), registrations: repo),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Confirm registration'));
        await tester.pumpAndSettle();
        final confirm = tester
            .getSemantics(find.text('Confirm registration'))
            .getSemanticsData();
        expect(confirm.label, contains('Confirm registration'));
        expect(confirm.hasAction(ui.SemanticsAction.tap), isTrue);
        expect(
          tester
              .getSize(
                find.widgetWithText(EPPrimaryButton, 'Confirm registration'),
              )
              .shortestSide,
          greaterThanOrEqualTo(48),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        repo.existing = _ticket;
        final container = ProviderScope.containerOf(
          tester.element(find.byType(RegistrationScreen)),
        );
        container.invalidate(
          registrationTicketProvider((eventId: _event.id, userId: _user.id)),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('View my ticket'));
        await tester.pumpAndSettle();
        final ticket = tester
            .getSemantics(find.text('View my ticket'))
            .getSemanticsData();
        expect(ticket.label, contains('View my ticket'));
        expect(ticket.hasAction(ui.SemanticsAction.tap), isTrue);
        expect(
          tester
              .getSize(find.widgetWithText(EPPrimaryButton, 'View my ticket'))
              .shortestSide,
          greaterThanOrEqualTo(48),
        );
        final ticketsTab = tester
            .getSemantics(find.text('Tickets'))
            .getSemanticsData();
        expect(ticketsTab.hasFlag(ui.SemanticsFlag.isSelected), isTrue);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'staggered content moves into place and reduced motion is immediate',
    (tester) async {
      Widget reveal(bool reduced) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const Scaffold(
            body: Center(
              child: TargetReveal(index: 2, child: Text('Animated content')),
            ),
          ),
        ),
      );
      await tester.pumpWidget(reveal(false));
      final initial = tester.getTopLeft(find.text('Animated content')).dy;
      await tester.pump(const Duration(milliseconds: 350));
      final middle = tester.getTopLeft(find.text('Animated content')).dy;
      await tester.pump(const Duration(seconds: 1));
      final end = tester.getTopLeft(find.text('Animated content')).dy;
      expect(initial, greaterThan(middle));
      expect(middle, greaterThan(end));
      await tester.pumpWidget(reveal(true));
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('Animated content')).dy,
        closeTo(end, 0.01),
      );
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets('08 capacity ring draws to the real full value', (tester) async {
    await setPhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EventFullScreen(event: _fullEvent),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final ring = find.byType(CircularProgressIndicator);
    final middle = tester.widget<CircularProgressIndicator>(ring).value!;
    await tester.pump(const Duration(seconds: 2));
    final end = tester.widget<CircularProgressIndicator>(ring).value!;
    expect(middle, greaterThan(0));
    expect(middle, lessThan(1));
    expect(end, closeTo(1, 0.001));
  });

  testWidgets('orbit pauses on lifecycle changes and respects reduced motion', (
    tester,
  ) async {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    Widget orbit(bool reduced) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const Scaffold(
          body: Center(child: TargetOrbit(icon: Icons.check)),
        ),
      ),
    );
    await tester.pumpWidget(orbit(false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(orbit(true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
