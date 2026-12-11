import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/ticket.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/providers/data_providers.dart';
import 'package:eventpulse/screens/attendee/my_tickets_screen.dart';
import 'package:eventpulse/widgets/common/qr_ticket_view.dart';
import 'package:eventpulse/widgets/ep/ep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

Widget host(Widget child) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('EP button responds, and loading prevents a second action', (tester) async {
    var count = 0;
    await tester.pumpWidget(host(EPPrimaryButton(label: 'Register', onPressed: () => count++)));
    await tester.tap(find.text('Register'));
    expect(count, 1);
    await tester.pumpWidget(host(EPPrimaryButton(label: 'Register', isLoading: true, onPressed: () => count++)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(EPPrimaryButton));
    expect(count, 1);
  });

  testWidgets('EP button gives press feedback and returns to rest', (tester) async {
    await tester.pumpWidget(host(Center(
      child: EPPrimaryButton(label: 'Register', onPressed: () {}),
    )));
    final scale = find.descendant(
      of: find.byType(EPPrimaryButton),
      matching: find.byType(AnimatedScale),
    );
    expect(tester.widget<AnimatedScale>(scale).scale, 1);
    final gesture = await tester.startGesture(tester.getCenter(find.byType(EPPrimaryButton)));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(scale).scale, 0.97);
    await gesture.up();
    await tester.pump();
    expect(tester.widget<AnimatedScale>(scale).scale, 1);
  });

  testWidgets('sticky button shrinks vertically and still supports large text', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.8)),
        child: child!,
      ),
      home: Scaffold(
        body: const Center(child: Text('Event content')),
        bottomNavigationBar: EPCtaBar(
          child: Row(children: [
            const Text('Free'),
            const SizedBox(width: 12),
            Expanded(child: EPPrimaryButton(label: 'Registration closed', onPressed: () {})),
          ]),
        ),
      ),
    ));
    expect(find.text('Event content'), findsOneWidget);
    final size = tester.getSize(find.byType(EPPrimaryButton));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.height, lessThan(160));
    expect(tester.takeException(), isNull);
  });

  testWidgets('EP field handles multiline input and password visibility', (tester) async {
    final comment = TextEditingController();
    final password = TextEditingController();
    addTearDown(comment.dispose);
    addTearDown(password.dispose);
    await tester.pumpWidget(host(ListView(children: [
      EPTextField(controller: comment, label: 'Comment', isMultiline: true),
      EPTextField(controller: password, label: 'Password', isPassword: true),
    ])));
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextFormField).first, 'A useful comment');
    expect(comment.text, 'A useful comment');
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('search keeps its context-specific accessible name after typing', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    try {
      await tester.pumpWidget(host(EPSearchField(
        controller: controller,
        hint: 'Search by name or email',
      )));
      await tester.enterText(find.byType(TextField), 'Ayesha');
      await tester.pump();
      final field = tester.getSemantics(find.byType(TextField)).getSemanticsData();
      expect('${field.label} ${field.hint}', contains('Search by name or email'));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('segmented control dispatches selected option', (tester) async {
    var value = 0;
    await tester.pumpWidget(host(EPSegmentedControl(
      options: const ['Upcoming', 'Past'],
      selectedIndex: 0,
      onChanged: (i) => value = i,
    )));
    await tester.tap(find.text('Past'));
    expect(value, 1);
  });

  testWidgets('one dock renders and switches the requested tab', (tester) async {
    var value = -1;
    await tester.pumpWidget(host(EPBottomNav(
      currentIndex: 0,
      onTap: (i) => value = i,
      items: const [
        EPBottomNavItem(icon: Icons.home_outlined, label: 'Discover'),
        EPBottomNavItem(icon: Icons.confirmation_number_outlined, label: 'Tickets'),
        EPBottomNavItem(icon: Icons.notifications_outlined, label: 'Notifications'),
        EPBottomNavItem(icon: Icons.person_outline, label: 'Profile'),
      ],
    )));
    expect(find.byType(EPBottomNav), findsOneWidget);
    await tester.tap(find.text('Tickets'));
    expect(value, 1);
  });

  testWidgets('ticket view renders a QR and labels it with the opaque code', (tester) async {
    const ticket = Ticket(
      id: 'ticket-id',
      registrationId: 'registration-id',
      eventId: 'event-id',
      ticketCode: 'opaque-test-code',
      status: TicketStatus.valid,
      eventTitle: 'Real event',
    );
    await tester.pumpWidget(host(const SingleChildScrollView(child: QrTicketView(ticket: ticket))));
    expect(find.byType(QrImageView), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is Semantics &&
          widget.properties.label == 'Ticket QR code. Ticket code ${ticket.ticketCode}'),
      findsOneWidget,
    );
    expect(find.text('Real event'), findsOneWidget);
    expect(find.text('Valid · Not checked in'), findsOneWidget);
  });

  testWidgets('ticket tabs separate upcoming and past events', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tickets = [
      Ticket(id: 'future', registrationId: 'r1', eventId: 'e1', ticketCode: 'code1', status: TicketStatus.valid, eventTitle: 'Future event', eventDate: today.add(const Duration(days: 2))),
      Ticket(id: 'past', registrationId: 'r2', eventId: 'e2', ticketCode: 'code2', status: TicketStatus.used, eventTitle: 'Past event', eventDate: today.subtract(const Duration(days: 2))),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => null),
        myTicketsProvider.overrideWith((ref) async => tickets),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const MyTicketsScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Future event'), findsOneWidget);
    expect(find.text('Past event'), findsNothing);
    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();
    expect(find.text('Past event'), findsOneWidget);
    expect(find.text('Future event'), findsNothing);
  });
}
