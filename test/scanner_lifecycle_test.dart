import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:eventpulse/core/services/connectivity_service.dart';
import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket_verification.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/ticket_repository.dart';
import 'package:eventpulse/screens/volunteer/scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
// These two types are used by the plugin's public platform interface but are
// not exported by its barrel file in mobile_scanner 5.2.3.
import 'package:mobile_scanner/src/mobile_scanner_view_attributes.dart';
import 'package:mobile_scanner/src/objects/start_options.dart';

const _first = UserProfile(
  id: 'first', email: 'first@example.test', fullName: 'First Volunteer',
  phone: '', role: UserRole.volunteer, status: AccountStatus.active,
);
const _second = UserProfile(
  id: 'second', email: 'second@example.test', fullName: 'Second Volunteer',
  phone: '', role: UserRole.volunteer, status: AccountStatus.active,
);

class _Auth extends AuthNotifier {
  _Auth() : super(AuthRepository()) {
    state = const AuthState(profile: _first);
  }
}

class _Connection extends ConnectivityService {
  _Connection() : super(Connectivity());
  Future<bool> answer = Future.value(true);
  int calls = 0;
  @override
  Future<bool> get isOnline {
    calls++;
    return answer;
  }
}

class _Tickets extends TicketRepository {
  int calls = 0;
  Future<TicketVerification> answer = Future.value(const TicketVerification(outcome: VerificationOutcome.success));
  @override
  Future<TicketVerification> verifyTicket({required String ticketCode, required String eventId}) {
    calls++;
    return answer;
  }
}

class _ScannerPlatform extends MobileScannerPlatform {
  final _captures = StreamController<BarcodeCapture?>.broadcast();
  final _torch = StreamController<TorchState>.broadcast();
  final _zoom = StreamController<double>.broadcast();
  int starts = 0;
  int stops = 0;
  int disposals = 0;
  bool deny = false;
  Completer<void>? startGate;

  @override
  Stream<BarcodeCapture?> get barcodesStream => _captures.stream;
  @override
  Stream<TorchState> get torchStateStream => _torch.stream;
  @override
  Stream<double> get zoomScaleStateStream => _zoom.stream;

  @override
  Future<MobileScannerViewAttributes> start(StartOptions options) async {
    starts++;
    if (startGate != null) await startGate!.future;
    if (deny) {
      throw const MobileScannerException(errorCode: MobileScannerErrorCode.permissionDenied);
    }
    return const MobileScannerViewAttributes(
      currentTorchMode: TorchState.off, numberOfCameras: 1, size: Size(640, 480),
    );
  }

  @override
  Future<void> stop() async { stops++; }
  @override
  Future<void> dispose() async { disposals++; }
  @override
  Future<void> updateScanWindow(Rect? window) async {}
  @override
  Widget buildCameraView() => const ColoredBox(color: Colors.black);

  void scan(String value) => _captures.add(BarcodeCapture(
        barcodes: [Barcode(format: BarcodeFormat.qrCode, rawValue: value)],
      ));

  Future<void> close() async {
    await _captures.close();
    await _torch.close();
    await _zoom.close();
  }
}

Widget _app(_Auth auth, _Connection connection, _Tickets tickets) {
  final event = AppEvent(
    id: 'event', organizerId: 'organizer', title: 'Test event', description: 'Test',
    categoryId: 'category', date: DateTime(2030, 1, 2),
    startTime: DateTime(2030, 1, 2, 10), endTime: DateTime(2030, 1, 2, 12),
    venue: 'Hall', capacity: 10, status: EventStatus.approved,
  );
  return ProviderScope(
    overrides: [
      authProvider.overrideWith((ref) => auth),
      connectivityServiceProvider.overrideWithValue(connection),
      ticketRepositoryProvider.overrideWithValue(tickets),
      eventDetailProvider.overrideWith((ref, id) async => event),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!,
      ),
      home: const ScannerScreen(eventId: 'event'),
    ),
  );
}

Future<void> _openScanner(WidgetTester tester, _Auth auth, _Connection connection, _Tickets tickets) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(_app(auth, connection, tickets));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Allow camera'));
  await tester.pumpAndSettle();
}

void main() {
  late MobileScannerPlatform original;
  late _ScannerPlatform platform;

  setUp(() {
    original = MobileScannerPlatform.instance;
    platform = _ScannerPlatform();
    MobileScannerPlatform.instance = platform;
  });

  tearDown(() async {
    MobileScannerPlatform.instance = original;
    await platform.close();
  });

  testWidgets('scanner stops for verification, results, background and sign-out', (tester) async {
    final auth = _Auth();
    final connection = _Connection();
    final tickets = _Tickets();
    await _openScanner(tester, auth, connection, tickets);
    expect(platform.starts, 1);

    platform.scan('ticket-one');
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tickets.calls, 1);
    expect(platform.stops, 1);
    expect(find.text('Checked in'), findsOneWidget);

    await tester.tap(find.text('Scan next'));
    await tester.pumpAndSettle();
    expect(platform.starts, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(platform.stops, 2);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(platform.starts, 3);

    auth.clearLocalSession();
    await tester.pump();
    expect(platform.stops, 3);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(platform.disposals, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an already-used scan shows the original attendee and check-in time', (tester) async {
    final tickets = _Tickets()..answer = Future.value(TicketVerification(
      outcome: VerificationOutcome.alreadyUsed,
      attendeeName: 'Synthetic Attendee',
      checkedInAt: DateTime.utc(2030, 1, 2, 10, 30),
    ));
    await _openScanner(tester, _Auth(), _Connection(), tickets);
    platform.scan('used-ticket');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Already checked in'), findsOneWidget);
    expect(find.text('Attendee: Synthetic Attendee'), findsOneWidget);
    expect(find.textContaining('Checked in:'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('unrelated scan outcomes discard any unexpected identity fields', () {
    final result = TicketVerification.fromJson({
      'outcome': 'wrongEvent',
      'attendee_name': 'Unexpected person',
      'checked_in_at': '2030-01-02T10:30:00Z',
    });
    expect(result.outcome, VerificationOutcome.wrongEvent);
    expect(result.attendeeName, isNull);
    expect(result.checkedInAt, isNull);
  });

  testWidgets('a new session restarts the camera and prevents the old RPC', (tester) async {
    final auth = _Auth();
    final connection = _Connection();
    final tickets = _Tickets();
    final online = Completer<bool>();
    connection.answer = online.future;
    await _openScanner(tester, auth, connection, tickets);
    platform.scan('old-ticket');
    await tester.pump();
    await tester.pump();
    expect(connection.calls, 1);
    expect(platform.stops, 1);

    auth.updateLocalProfile(_second);
    await tester.pump();
    await tester.pump();
    expect(platform.starts, 2);
    online.complete(true);
    await tester.pump();
    expect(tickets.calls, 0);
    expect(find.text('Scan tickets'), findsOneWidget);

    platform.scan('new-ticket');
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tickets.calls, 1);
    expect(find.text('Checked in'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('old verification result is ignored even if the same account returns', (tester) async {
    final auth = _Auth();
    final connection = _Connection();
    final tickets = _Tickets();
    final result = Completer<TicketVerification>();
    tickets.answer = result.future;
    await _openScanner(tester, auth, connection, tickets);
    platform.scan('old-ticket');
    await tester.pump();
    await tester.pump();
    expect(tickets.calls, 1);
    auth.updateLocalProfile(_second);
    await tester.pump();
    auth.updateLocalProfile(_first);
    await tester.pump();
    result.complete(const TicketVerification(outcome: VerificationOutcome.success));
    await tester.pump();
    expect(find.text('Checked in'), findsNothing);
    expect(find.text('Scan tickets'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding during camera start stops it after startup completes', (tester) async {
    final gate = Completer<void>();
    platform.startGate = gate;
    final auth = _Auth();
    final connection = _Connection();
    final tickets = _Tickets();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(_app(auth, connection, tickets));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow camera'));
    await tester.pump();
    expect(platform.starts, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(platform.stops, 0);
    gate.complete();
    await tester.pump();
    await tester.pump();
    expect(platform.stops, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(platform.disposals, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a denied camera can be explicitly retried after permission changes', (tester) async {
    platform.deny = true;
    await _openScanner(tester, _Auth(), _Connection(), _Tickets());
    expect(find.text('Camera is turned off'), findsOneWidget);
    expect(platform.starts, 1);
    platform.deny = false;
    await tester.tap(find.text('Try camera again'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(platform.disposals, 1, reason: 'starts=${platform.starts}, resetting=${find.text('Starting camera…').evaluate().length}, unavailable=${find.text('Camera unavailable').evaluate().length}, denied=${find.text('Camera is turned off').evaluate().length}');
    expect(platform.starts, 2);
    expect(find.text('Scan tickets'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(platform.disposals, 2);
    expect(tester.takeException(), isNull);
  });
}
