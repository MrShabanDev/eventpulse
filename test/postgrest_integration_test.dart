// These tests run only with the disposable local PostgREST fixture started by
// test/database/run_postgrest_integration.py. They do not contact Supabase.
import 'dart:io';

import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/repositories/event_repository.dart';
import 'package:eventpulse/repositories/registration_repository.dart';
import 'package:eventpulse/repositories/ticket_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _firstUser = '00000000-0000-0000-0000-000000000002';
const _secondUser = '00000000-0000-0000-0000-000000000003';
const _specialEvent = '10000000-0000-0000-0000-000000000001';
const _singleSeatEvent = '10000000-0000-0000-0000-000000000004';
const _oldTicket = '30000000-0000-0000-0001-000000000001';

class _FixtureEvents extends EventRepository {
  _FixtureEvents(this._client);
  final SupabaseClient _client;
  @override
  SupabaseClient get client => _client;
}

class _FixtureRegistrations extends RegistrationRepository {
  _FixtureRegistrations(this._client);
  final SupabaseClient _client;
  @override
  SupabaseClient get client => _client;
}

class _FixtureScanner extends TicketRepository {
  _FixtureScanner(this._client);
  final SupabaseClient _client;
  @override
  SupabaseClient get client => _client;
}

void main() {
  if (!Platform.environment.containsKey('EP_REST_FIXTURE_URL')) {
    test(
      'local PostgREST fixture is run separately in CI',
      () {},
      skip: 'Requires the isolated PostgREST fixture',
    );
    return;
  }

  HttpOverrides? previousOverrides;
  final clients = <SupabaseClient>[];
  late SupabaseClient first;
  late SupabaseClient second;
  late SupabaseClient volunteer;
  late _FixtureEvents events;
  late _FixtureRegistrations firstRegistrations;
  late _FixtureRegistrations secondRegistrations;

  setUpAll(() {
    final baseUrl = Platform.environment['EP_REST_FIXTURE_URL'] ?? '';
    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        uri.scheme != 'http' ||
        uri.host != '127.0.0.1' ||
        !uri.hasPort) {
      throw StateError(
        'Refusing to run without the isolated loopback fixture URL',
      );
    }
    SupabaseClient clientFor(String role) {
      final token = Platform.environment['EP_REST_TOKEN_$role'];
      if (token == null || token.isEmpty) {
        throw StateError('Missing synthetic fixture token');
      }
      final client = SupabaseClient(
        baseUrl,
        'fixture-public-key',
        headers: {'Authorization': 'Bearer $token'},
      );
      clients.add(client);
      return client;
    }

    // Flutter's widget-test binding normally blocks HTTP. This is a dedicated
    // test process, and all requests are directed to the loopback-only proxy.
    previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    first = clientFor('FIRST');
    second = clientFor('SECOND');
    volunteer = clientFor('VOLUNTEER');
    events = _FixtureEvents(first);
    firstRegistrations = _FixtureRegistrations(first);
    secondRegistrations = _FixtureRegistrations(second);
  });

  tearDownAll(() async {
    try {
      for (final client in clients) {
        await client.dispose();
      }
    } finally {
      HttpOverrides.global = previousOverrides;
    }
  });

  test(
    'search handles reserved characters, quotes and a literal backslash',
    () async {
      final normal = await events.listApproved(search: 'Tech');
      expect(
        normal.map((event) => event.title),
        containsAll(['Tech General', 'Tech, (AI) "Forum" \\ North']),
      );
      expect(
        normal.any((event) => event.title == 'Tech Hidden Draft'),
        isFalse,
      );
      final categories = await events.listCategories();
      final conference = categories.singleWhere(
        (item) => item.name == 'Conference',
      );
      final workshop = categories.singleWhere(
        (item) => item.name == 'Workshop',
      );
      expect(
        await events.listApproved(search: 'Tech', categoryId: conference.id),
        hasLength(2),
      );
      expect(
        await events.listApproved(search: 'Tech', categoryId: workshop.id),
        isEmpty,
      );
      expect(
        (await events.listApproved(search: 'South Hall')).single.title,
        'Tech General',
      );

      final exact = await events.listApproved(
        search: 'Tech, (AI) "Forum" \\ North',
      );
      expect(exact.map((event) => event.id), [_specialEvent]);

      final attemptedSyntax = await events.listApproved(
        search: '",status.eq.draft,or(title.ilike.*',
      );
      expect(attemptedSyntax, isEmpty);
    },
  );

  test(
    'a ticket beyond the first 100 remains accessible only to its owner',
    () async {
      final bounded = await firstRegistrations.myTickets(_firstUser);
      expect(bounded, hasLength(100));
      expect(bounded.any((ticket) => ticket.id == _oldTicket), isFalse);

      final old = await firstRegistrations.myTicketById(_oldTicket, _firstUser);
      expect(old, isNotNull);
      expect(old!.eventTitle, 'Archive Fixture 1');
      expect(old.attendeeName, 'First Attendee');
      expect(old.status, TicketStatus.valid);

      expect(
        await secondRegistrations.myTicketById(_oldTicket, _secondUser),
        isNull,
      );
      // Even a caller who forges the filter value cannot bypass ticket RLS.
      expect(
        await secondRegistrations.myTicketById(_oldTicket, _firstUser),
        isNull,
      );
      await expectLater(
        firstRegistrations.myTicketById('not-a-uuid', _firstUser),
        throwsA(isA<PostgrestException>()),
      );
    },
  );

  test(
    'registration, capacity and scanner receipt work through PostgREST',
    () async {
      final ticket = await firstRegistrations.registerForEvent(
        _singleSeatEvent,
      );
      expect(ticket.status, TicketStatus.valid);
      expect(ticket.eventId, _singleSeatEvent);
      expect(ticket.ticketCode, isNotEmpty);
      final repeated = await firstRegistrations.registerForEvent(
        _singleSeatEvent,
      );
      expect(repeated.id, ticket.id);
      final existing = await firstRegistrations.existingTicket(
        _singleSeatEvent,
        _firstUser,
      );
      expect(existing?.id, ticket.id);

      final detail = await events.getById(_singleSeatEvent);
      expect(detail.registrationCount, 1);
      expect(detail.isFull, isTrue);
      expect(detail.organizerName, 'Fixture Organizer');
      await expectLater(
        secondRegistrations.registerForEvent(_singleSeatEvent),
        throwsA(
          isA<PostgrestException>().having(
            (error) => error.message,
            'message',
            contains('event is full'),
          ),
        ),
      );

      final unassigned = await _FixtureScanner(
        second,
      ).verifyTicket(ticketCode: ticket.ticketCode, eventId: _singleSeatEvent);
      expect(unassigned.outcome, VerificationOutcome.notAssigned);
      expect(unassigned.attendeeName, isNull);
      expect(unassigned.checkedInAt, isNull);
      final scanner = _FixtureScanner(volunteer);
      final wrongEvent = await scanner.verifyTicket(
        ticketCode: ticket.ticketCode,
        eventId: _specialEvent,
      );
      expect(wrongEvent.outcome, VerificationOutcome.wrongEvent);
      expect(wrongEvent.attendeeName, isNull);
      expect(wrongEvent.checkedInAt, isNull);
      final firstScan = await scanner.verifyTicket(
        ticketCode: ticket.ticketCode,
        eventId: _singleSeatEvent,
      );
      expect(firstScan.outcome, VerificationOutcome.success);
      expect(firstScan.attendeeName, 'First Attendee');
      expect(firstScan.checkedInAt, isNotNull);
      final secondScan = await scanner.verifyTicket(
        ticketCode: ticket.ticketCode,
        eventId: _singleSeatEvent,
      );
      expect(secondScan.outcome, VerificationOutcome.alreadyUsed);
      expect(secondScan.checkedInAt, firstScan.checkedInAt);
      expect(
        (await firstRegistrations.myTicketById(ticket.id, _firstUser))?.status,
        TicketStatus.used,
      );
    },
  );
}
