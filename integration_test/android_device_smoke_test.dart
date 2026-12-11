// Runs on an Android emulator or device. Backend data below is synthetic;
// this is not a hosted Supabase, Firebase, camera or physical-device test.
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:eventpulse/core/config/app_config.dart';
import 'package:eventpulse/core/services/connectivity_service.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/main.dart' as app;
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/event_repository.dart';
import 'package:eventpulse/repositories/registration_repository.dart';
import 'package:eventpulse/routing/app_routes.dart';
import 'package:eventpulse/screens/attendee/event_details_screen.dart';
import 'package:eventpulse/screens/attendee/registration_screen.dart';
import 'package:eventpulse/screens/attendee/registration_success_screen.dart';
import 'package:eventpulse/screens/attendee/search_screen.dart';
import 'package:eventpulse/screens/attendee/ticket_detail_screen.dart';
import 'package:eventpulse/widgets/common/qr_ticket_view.dart';
import 'package:eventpulse/widgets/ep/ep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';

const _user = UserProfile(
  id: 'device-attendee',
  email: 'attendee@example.test',
  fullName: 'Device Test Attendee',
  phone: '12345',
  university: 'Example University',
  department: 'Computing',
  role: UserRole.attendee,
  status: AccountStatus.active,
);

final _availableEvent = AppEvent(
  id: 'device-available',
  organizerId: 'device-organizer',
  title: 'Technology Open Day',
  description: 'A synthetic event with available places.',
  categoryId: 'technology',
  categoryName: 'Technology',
  organizerName: 'Example Organizer',
  date: DateTime(2035, 12, 14),
  startTime: DateTime(2035, 12, 14, 10),
  endTime: DateTime(2035, 12, 14, 13),
  venue: 'Example Hall',
  capacity: 100,
  registrationCount: 20,
  status: EventStatus.approved,
);

final _fullEvent = AppEvent(
  id: 'device-full',
  organizerId: 'device-organizer',
  title: 'Full Technology Event',
  description: 'A synthetic event that is full.',
  categoryId: 'technology',
  categoryName: 'Technology',
  organizerName: 'Example Organizer',
  date: DateTime(2035, 12, 15),
  startTime: DateTime(2035, 12, 15, 10),
  endTime: DateTime(2035, 12, 15, 13),
  venue: 'Example Hall',
  capacity: 1,
  registrationCount: 1,
  status: EventStatus.approved,
);

const _ticket = Ticket(
  id: 'device-ticket',
  registrationId: 'device-registration',
  eventId: 'device-available',
  ticketCode: 'synthetic-device-ticket',
  status: TicketStatus.valid,
  eventTitle: 'Technology Open Day',
  attendeeName: 'Device Test Attendee',
);

class _FixtureEvents extends EventRepository {
  @override
  Future<List<Category>> listCategories({bool activeOnly = true}) async =>
      const [Category(id: 'technology', name: 'Technology')];

  @override
  Future<List<AppEvent>> listApproved({
    String? search,
    String? categoryId,
  }) async {
    final query = (search ?? '').toLowerCase();
    return [_availableEvent, _fullEvent].where((event) {
      final matchesText =
          event.title.toLowerCase().contains(query) ||
          event.venue.toLowerCase().contains(query);
      return matchesText &&
          (categoryId == null || categoryId == event.categoryId);
    }).toList();
  }

  @override
  Future<AppEvent> getById(String eventId) async {
    if (eventId == _availableEvent.id) return _availableEvent;
    if (eventId == _fullEvent.id) return _fullEvent;
    throw StateError('Unknown synthetic event');
  }
}

class _FixtureRegistrations extends RegistrationRepository {
  Ticket? ticket;
  int registrationCalls = 0;

  @override
  Future<Ticket?> existingTicket(String eventId, String attendeeId) async =>
      attendeeId == _user.id && ticket?.eventId == eventId ? ticket : null;

  @override
  Future<Ticket> registerForEvent(String eventId) async {
    if (eventId != _availableEvent.id) throw StateError('Unexpected event');
    registrationCalls++;
    ticket = _ticket;
    return _ticket;
  }

  @override
  Future<Ticket?> myTicketById(String ticketId, String attendeeId) async =>
      attendeeId == _user.id && ticket?.id == ticketId ? ticket : null;
}

class _FixtureOnline extends ConnectivityService {
  _FixtureOnline() : super(Connectivity());

  @override
  Future<bool> get isOnline async => true;
}

GoRouter _router(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (_, __) => const Scaffold(body: Text('Fixture home')),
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
      path: AppRoutes.registrationSuccess,
      builder: (_, state) =>
          RegistrationSuccessScreen(eventId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: AppRoutes.ticketDetail,
      builder: (_, state) =>
          TicketDetailScreen(ticketId: state.pathParameters['id']!),
    ),
  ],
);

Widget _fixtureApp(
  GoRouter router,
  _FixtureRegistrations registrations,
) => ProviderScope(
  overrides: [
    currentUserProvider.overrideWith((ref) => _user),
    eventRepositoryProvider.overrideWithValue(_FixtureEvents()),
    registrationRepositoryProvider.overrideWithValue(registrations),
    connectivityServiceProvider.overrideWithValue(_FixtureOnline()),
  ],
  child: MaterialApp.router(
    theme: AppTheme.light,
    routerConfig: router,
    // Deterministic reduced-motion UI; animation fidelity needs separate review.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
  ),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'production startup shows setup guidance without backend configuration',
    (tester) async {
      expect(AppConfig.isSupabaseConfigured, isFalse);
      await app.main();
      await tester.pumpAndSettle();
      expect(find.text('Backend not configured'), findsOneWidget);
    },
  );

  testWidgets('Android connectivity plugin responds', (tester) async {
    final results = await Connectivity().checkConnectivity();
    expect(results, isNotEmpty);
  });

  testWidgets('06–08 search, empty recovery and full event run on device', (
    tester,
  ) async {
    final router = _router(AppRoutes.search);
    addTearDown(router.dispose);
    await tester.pumpWidget(_fixtureApp(router, _FixtureRegistrations()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'no-matching-event');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('No events match'), findsOneWidget);
    expect(find.textContaining('0 events found'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Full Technology Event'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Full Technology Event'));
    await tester.pumpAndSettle();

    final action = find.widgetWithText(EPPrimaryButton, 'Registration closed');
    expect(action, findsOneWidget);
    expect(tester.widget<EPPrimaryButton>(action).onPressed, isNull);
    await tester.ensureVisible(find.text('About this event'));
    await tester.pumpAndSettle();
    expect(find.text('A synthetic event that is full.'), findsOneWidget);
  });

  testWidgets(
    '09–10 review, registration and ticket destination run on device',
    (tester) async {
      final router = _router(AppRoutes.eventDetailsPath(_availableEvent.id));
      final registrations = _FixtureRegistrations();
      addTearDown(router.dispose);
      await tester.pumpWidget(_fixtureApp(router, registrations));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.text('Review registration'), findsOneWidget);
      expect(find.text('Device Test Attendee'), findsOneWidget);
      expect(find.text('Example University'), findsOneWidget);
      await tester.ensureVisible(find.text('Confirm registration'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm registration'));
      await tester.pumpAndSettle();
      expect(registrations.registrationCalls, 1);
      expect(find.text("You're registered!"), findsOneWidget);
      expect(find.byType(QrTicketView), findsOneWidget);

      // Return to the real event details route with the synthetic ticket stored.
      router.go(AppRoutes.eventDetailsPath(_availableEvent.id));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My registration'));
      await tester.pumpAndSettle();
      expect(find.text("You're already registered"), findsOneWidget);
      await tester.ensureVisible(find.text('View my ticket'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View my ticket'));
      await tester.pumpAndSettle();
      expect(find.byType(TicketDetailScreen), findsOneWidget);
      expect(find.byType(QrTicketView), findsOneWidget);
      expect(registrations.registrationCalls, 1);
    },
  );
}
