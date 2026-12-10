import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/core/utils/result.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/repositories/registration_repository.dart';
import 'package:eventpulse/screens/attendee/registration_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = UserProfile(
  id: 'user', email: 'user@example.test', fullName: 'Test User', phone: '',
  role: UserRole.attendee, status: AccountStatus.active,
);

class _Auth extends AuthNotifier {
  _Auth() : super(AuthRepository()) { state = const AuthState(profile: _user); }
}

class _Tickets extends RegistrationRepository {
  _Tickets(this.status);
  final TicketStatus status;
  @override
  Future<Ticket?> existingTicket(String eventId, String attendeeId) async => Ticket(
    id: 'ticket', registrationId: 'registration', eventId: eventId,
    ticketCode: 'EP-synthetic', status: status,
  );
}

Widget _screen(TicketStatus status) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => _Auth()),
    registrationRepositoryProvider.overrideWithValue(_Tickets(status)),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const RegistrationSuccessScreen(eventId: 'event')),
);

void main() {
  testWidgets('a valid ticket shows registration confirmation', (tester) async {
    await tester.pumpWidget(_screen(TicketStatus.valid));
    await tester.pumpAndSettle();
    expect(find.text("You're registered!"), findsOneWidget);
    expect(find.text('Your ticket is ready. Show this QR code at the entrance.'), findsOneWidget);
  });

  testWidgets('an invalidated ticket is never presented as valid admission', (tester) async {
    await tester.pumpWidget(_screen(TicketStatus.invalidated));
    await tester.pumpAndSettle();
    expect(find.text('Ticket no longer valid'), findsOneWidget);
    expect(find.text("You're registered!"), findsNothing);
    expect(find.text('Your ticket is ready. Show this QR code at the entrance.'), findsNothing);
  });

  testWidgets('an already-used ticket is not presented as a fresh ticket', (tester) async {
    await tester.pumpWidget(_screen(TicketStatus.used));
    await tester.pumpAndSettle();
    expect(find.text('This ticket has already been used for entry.'), findsOneWidget);
    expect(find.text("You're registered!"), findsNothing);
  });

  test('unrecognized security-sensitive statuses fail closed', () {
    expect(() => TicketStatusX.fromValue(null), throwsFormatException);
    expect(() => TicketStatusX.fromValue('future_status'), throwsFormatException);
    expect(() => AccountStatusX.fromValue(null), throwsFormatException);
    expect(() => AccountStatusX.fromValue('future_status'), throwsFormatException);
  });

  test('a lost response is described as uncertain, not as a failed transaction', () {
    final message = ErrorMessages.friendly(Exception('network timeout'));
    expect(message, contains('check its status'));
    expect(message, isNot(contains('has not been completed')));
    expect(VerificationOutcome.unknown.message, contains('could not be confirmed'));
  });
}
