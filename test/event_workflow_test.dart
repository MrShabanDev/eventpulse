import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:eventpulse/core/services/connectivity_service.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/category.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/models/seat_request.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/admin_repository.dart';
import 'package:eventpulse/repositories/event_repository.dart';
import 'package:eventpulse/repositories/registration_repository.dart';
import 'package:eventpulse/routing/app_routes.dart';
import 'package:eventpulse/screens/admin/event_review_screen.dart';
import 'package:eventpulse/screens/admin/admin_seat_requests_screen.dart';
import 'package:eventpulse/screens/attendee/registration_screen.dart';
import 'package:eventpulse/screens/organizer/create_event_screen.dart';
import 'package:eventpulse/widgets/common/app_button.dart';
import 'package:eventpulse/widgets/ep/ep_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _user = UserProfile(
  id: 'user', email: 'user@example.test', fullName: 'Test User', phone: '123',
  role: UserRole.organizer, status: AccountStatus.active,
);

class _TestAuth extends AuthNotifier {
  _TestAuth() : super(AuthRepository()) { state = const AuthState(profile: _user); }
}

AppEvent _event({EventStatus status = EventStatus.draft, String title = 'Test event'}) => AppEvent(
  id: 'event', organizerId: 'user', title: title, description: 'A description',
  categoryId: 'category', date: DateTime(2030, 1, 2),
  startTime: DateTime(2030, 1, 2, 10), endTime: DateTime(2030, 1, 2, 12),
  venue: 'Hall', capacity: 10, status: status,
);

class _LoadingEventRepository extends EventRepository {
  int calls = 0;
  Completer<AppEvent>? pending;
  @override
  Future<AppEvent> getById(String id) async {
    calls++;
    if (pending != null) return pending!.future;
    if (calls == 1) throw StateError('network failed');
    return _event();
  }
}

class _PendingConnectivity extends ConnectivityService {
  _PendingConnectivity() : super(Connectivity());
  final answer = Completer<bool>();
  int calls = 0;
  @override
  Future<bool> get isOnline { calls++; return answer.future; }
}

class _PendingRegistrationRepository extends RegistrationRepository {
  final result = Completer<Ticket>();
  int calls = 0;
  @override
  Future<Ticket?> existingTicket(String eventId, String attendeeId) async => null;
  @override
  Future<Ticket> registerForEvent(String eventId) { calls++; return result.future; }
}

class _PendingSeatDecision extends AdminRepository {
  final result = Completer<void>();
  int calls = 0;
  bool? approved;
  @override
  Future<void> decideSeatRequest({required String requestId, required bool approved}) {
    calls++;
    this.approved = approved;
    return result.future;
  }
}

Widget _registrationApp(_PendingConnectivity connectivity, _PendingRegistrationRepository repo, GoRouter router) {
  return ProviderScope(
    overrides: [
      authProvider.overrideWith((ref) => _TestAuth()),
      connectivityServiceProvider.overrideWithValue(connectivity),
      registrationRepositoryProvider.overrideWithValue(repo),
      eventDetailProvider.overrideWith((ref, id) async => _event(status: EventStatus.approved)),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

GoRouter _registrationRouter() => GoRouter(
  initialLocation: AppRoutes.registerEventPath('event'),
  routes: [
    GoRoute(path: AppRoutes.registerEvent, builder: (_, __) => const RegistrationScreen(eventId: 'event')),
    GoRoute(path: AppRoutes.registrationSuccess, builder: (_, __) => const Scaffold(body: Text('Registration complete'))),
  ],
);

void main() {
  testWidgets('edit load failure offers a retry and then loads the form', (tester) async {
    final repo = _LoadingEventRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        eventRepositoryProvider.overrideWithValue(repo),
        categoriesProvider.overrideWith((ref) async => [const Category(id: 'category', name: 'Workshop')]),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const CreateEventScreen(eventId: 'event')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text('Step 1 of 3 · Basics'), findsOneWidget);
    expect(find.text('Test event'), findsOneWidget);
  });

  testWidgets('disposing an edit form during loading is safe', (tester) async {
    final repo = _LoadingEventRepository()..pending = Completer<AppEvent>();
    await tester.pumpWidget(ProviderScope(
      overrides: [eventRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(theme: AppTheme.light, home: const CreateEventScreen(eventId: 'event')),
    ));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    repo.pending!.complete(_event());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('event form starts at the top and remains scrollable with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      overrides: [categoriesProvider.overrideWith((ref) async => [const Category(id: 'category', name: 'Workshop')])],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const CreateEventScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'The form must fit before validation.');
    expect(tester.getTopLeft(find.text('Create event')).dy, lessThan(90));
    await tester.scrollUntilVisible(find.text('Next'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Title is required.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('event creation steps retain fields when navigating back', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [categoriesProvider.overrideWith((ref) async => [const Category(id: 'category', name: 'Workshop')])],
      child: MaterialApp(theme: AppTheme.light, home: const CreateEventScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'My event');
    await tester.enterText(find.byType(TextFormField).at(1), 'A useful description');
    await tester.tap(find.text('Select category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Workshop').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3 · Date and venue'), findsOneWidget);
    await tester.ensureVisible(find.text('Back'));
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('My event'), findsOneWidget);
    expect(find.text('A useful description'), findsOneWidget);
  });

  testWidgets('registration cannot be submitted twice while connectivity is pending', (tester) async {
    final connectivity = _PendingConnectivity();
    final repo = _PendingRegistrationRepository();
    final router = _registrationRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_registrationApp(connectivity, repo, router));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(EPPrimaryButton, 'Confirm registration');
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.tap(confirm);
    expect(connectivity.calls, 1);
    connectivity.answer.complete(true);
    await tester.pump();
    expect(repo.calls, 1);
    repo.result.complete(const Ticket(
      id: 'ticket', registrationId: 'registration', eventId: 'event',
      ticketCode: 'EP-opaque', status: TicketStatus.valid,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Registration complete'), findsOneWidget);
  });

  testWidgets('registration stops after disposal while connectivity is pending', (tester) async {
    final connectivity = _PendingConnectivity();
    final repo = _PendingRegistrationRepository();
    final router = _registrationRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(_registrationApp(connectivity, repo, router));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(EPPrimaryButton, 'Confirm registration');
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    expect(connectivity.calls, 1);
    await tester.pumpWidget(const SizedBox());
    connectivity.answer.complete(true);
    await tester.pump();
    expect(repo.calls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pending seat decision blocks conflicting taps and survives disposal', (tester) async {
    final repo = _PendingSeatDecision();
    const request = SeatRequest(
      id: 'seat', eventId: 'event', organizerId: 'user', quantity: 2,
      reason: 'Additional seats needed', status: SeatRequestStatus.pending,
      eventTitle: 'Test event',
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _TestAuth()),
        adminRepositoryProvider.overrideWithValue(repo),
        pendingSeatRequestsProvider.overrideWith((ref) async => [request]),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const AdminSeatRequestsScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Approve'));
    await tester.tap(find.widgetWithText(AppButton, 'Reject'));
    expect(repo.calls, 1);
    expect(repo.approved, isTrue);
    await tester.pumpWidget(const SizedBox());
    repo.result.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin review filters events by status', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [reviewEventsProvider.overrideWith((ref, status) async => [
        _event(status: status, title: status == EventStatus.pendingReview ? 'Pending item' : 'Approved item'),
      ])],
      child: MaterialApp(theme: AppTheme.light, home: const EventReviewScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Pending item'), findsOneWidget);
    await tester.ensureVisible(find.text('Approved').first);
    await tester.tap(find.text('Approved').first);
    await tester.pumpAndSettle();
    expect(find.text('Approved item'), findsOneWidget);
    expect(find.text('Pending item'), findsNothing);
  });
}
