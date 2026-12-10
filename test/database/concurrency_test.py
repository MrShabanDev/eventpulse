#!/usr/bin/env python3
"""Overlapping transaction checks against the isolated PostgreSQL fixture.

Requires psycopg[binary] and the fresh fixture/security_test.sql to have run in
an expendable database named eventpulse_test. This is not a hosted Supabase,
load, isolation-level, network-failure or comprehensive adversarial test.
"""
import threading
import time

import psycopg

ORGANIZER = '00000000-0000-0000-0000-000000000001'
ATTENDEE = '00000000-0000-0000-0000-000000000002'
VOLUNTEER = '00000000-0000-0000-0000-000000000003'
ADMIN = '00000000-0000-0000-0000-000000000004'
SECOND_ATTENDEE = '00000000-0000-0000-0000-000000000005'
FULL_EVENT = '30000000-0000-0000-0000-000000000001'
RETRY_EVENT = '30000000-0000-0000-0000-000000000002'
CANCEL_FIRST_EVENT = '30000000-0000-0000-0000-000000000003'
REGISTER_FIRST_EVENT = '30000000-0000-0000-0000-000000000004'
SEAT_REQUEST = '40000000-0000-0000-0000-000000000001'


def check(condition, message):
    if not condition:
        raise AssertionError(message)


def session(user_id, name, role='authenticated'):
    check(role in ('authenticated', 'service_role'), 'Unexpected fixture role')
    db = psycopg.connect(application_name=name)
    # Bound all waits; a broken lock or test must fail instead of hanging CI.
    db.execute("set local statement_timeout = '15s'")
    db.execute("set local lock_timeout = '10s'")
    db.execute('set local role ' + role)
    db.execute("select set_config('request.jwt.claim.sub', %s, true)", (user_id,))
    return db


def overlap(observer, name, user_a, query_a, params_a, user_b, query_b, params_b,
            role_a='authenticated', role_b='authenticated'):
    """Hold A's uncommitted changes, observe B blocked on a DB lock, then commit A."""
    a = session(user_a, 'ep-race-a-' + name, role_a)
    b = session(user_b, 'ep-race-b-' + name, role_b)
    result = {}
    worker = None
    try:
        first = a.execute(query_a, params_a).fetchone()[0]

        def call_second():
            try:
                result['value'] = b.execute(query_b, params_b).fetchone()[0]
                b.commit()
            except Exception as error:  # preserve the actual database error for assertions
                result['error'] = error
                b.rollback()

        worker = threading.Thread(target=call_second, name='ep-race-' + name, daemon=True)
        worker.start()
        deadline = time.monotonic() + 7
        blocked = False
        while time.monotonic() < deadline:
            row = observer.execute(
                'select wait_event_type, %s = any(pg_blocking_pids(pid)) '
                'from pg_stat_activity where pid = %s',
                (a.info.backend_pid, b.info.backend_pid),
            ).fetchone()
            if row is not None and row == ('Lock', True):
                blocked = True
                break
            if not worker.is_alive():
                break
            time.sleep(0.05)
        check(blocked, f'{name}: second transaction did not block on a database lock: {result}')
        a.commit()
        worker.join(timeout=10)
        check(not worker.is_alive(), f'{name}: second transaction did not finish after commit')
        check('value' in result or 'error' in result, f'{name}: missing second result')
        return first, result
    finally:
        a.rollback()
        if worker is not None and worker.is_alive():
            b.cancel()
            worker.join(timeout=3)
        a.close()
        b.close()


def expect_error(result, message):
    error = result.get('error')
    check(isinstance(error, psycopg.Error), f'Expected database error {message!r}, got {result}')
    check(error.sqlstate == 'P0001' and message in str(error),
          f'Expected {message!r}, got {type(error).__name__}: {error}')


def expect_value(result):
    if 'error' in result:
        raise AssertionError(f'Unexpected second-transaction error: {result["error"]}') from result['error']
    return result['value']


def event_counts(db, event_id):
    return db.execute('''
        select e.status, e.capacity, e.registration_count, e.checked_in_count,
          (select count(*) from public.registrations r where r.event_id = e.id),
          (select count(*) from public.tickets t where t.event_id = e.id),
          (select count(*) from public.notifications n
             where n.related_event_id = e.id and n.type = 'registration_confirmed')
        from public.events e where e.id = %s
    ''', (event_id,)).fetchone()


def main():
    with psycopg.connect(autocommit=True, application_name='ep-race-observer') as db:
        database = db.execute('select current_database()').fetchone()[0]
        check(database == 'eventpulse_test',
              f'Refusing to insert test data into {database!r}; use an isolated eventpulse_test database')
        check(db.execute('select count(*) from public.profiles where id in (%s, %s, %s, %s, %s)',
                         (ORGANIZER, ATTENDEE, VOLUNTEER, ADMIN, SECOND_ATTENDEE)).fetchone()[0] == 5,
              'Run the isolated security fixture before the concurrency checks')
        # IDs are dedicated to this fixture; collisions fail rather than overwrite data.
        for event_id, capacity in [(FULL_EVENT, 1), (RETRY_EVENT, 10),
                                   (CANCEL_FIRST_EVENT, 2), (REGISTER_FIRST_EVENT, 2)]:
            db.execute('''
                insert into public.events(id, organizer_id, title, description, category_id,
                  event_date, start_time, end_time, venue, capacity, status)
                values (%s, %s, 'Race test event', 'Synthetic race-test description',
                  (select id from public.categories limit 1), current_date + 2,
                  now() + interval '2 days', now() + interval '2 days 2 hours',
                  'Test venue', %s, 'approved')
            ''', (event_id, ORGANIZER, capacity))
        db.execute('insert into public.volunteer_assignments(event_id, volunteer_id) values (%s, %s)',
                   (RETRY_EVENT, VOLUNTEER))

        register = 'select public.register_for_event(%s)'
        first, second = overlap(db, 'last-seat', ATTENDEE, register, (FULL_EVENT,),
                                SECOND_ATTENDEE, register, (FULL_EVENT,))
        check(first['status'] == 'valid', f'First registration failed: {first}')
        expect_error(second, 'event is full')
        check(event_counts(db, FULL_EVENT) == ('approved', 1, 1, 0, 1, 1, 1),
              f'Last-seat race created inconsistent rows: {event_counts(db, FULL_EVENT)}')
        print('PASS competing registrations: one seat, one ticket')

        first, second = overlap(db, 'same-attendee', ATTENDEE, register, (RETRY_EVENT,),
                                ATTENDEE, register, (RETRY_EVENT,))
        retried = expect_value(second)
        check(first['id'] == retried['id'] and first['ticket_code'] == retried['ticket_code'],
              f'Retry returned a different ticket: {first}, {retried}')
        check(event_counts(db, RETRY_EVENT) == ('approved', 10, 1, 0, 1, 1, 1),
              f'Registration retry created duplicate rows: {event_counts(db, RETRY_EVENT)}')
        print('PASS concurrent duplicate registration: same ticket')

        verify = 'select public.verify_ticket(%s, %s)'
        first_scan, second = overlap(db, 'same-ticket', VOLUNTEER, verify,
                                     (first['ticket_code'], RETRY_EVENT),
                                     VOLUNTEER, verify, (first['ticket_code'], RETRY_EVENT))
        second_scan = expect_value(second)
        check(first_scan['outcome'] == 'success' and second_scan['outcome'] == 'alreadyUsed',
              f'Unexpected simultaneous scan outcomes: {first_scan}, {second}')
        check(first_scan.get('attendee_name') == 'Attendee' and second_scan.get('attendee_name') == 'Attendee'
              and first_scan.get('checked_in_at') is not None
              and first_scan['checked_in_at'] == second_scan.get('checked_in_at'),
              'Simultaneous scans did not return the same authorized check-in receipt')
        check(event_counts(db, RETRY_EVENT) == ('approved', 10, 1, 1, 1, 1, 1),
              f'Check-in counter is inconsistent: {event_counts(db, RETRY_EVENT)}')
        check(db.execute('''select count(*) from public.check_ins c join public.tickets t on t.id = c.ticket_id
                            where t.event_id = %s and t.status = 'used' ''', (RETRY_EVENT,)).fetchone()[0] == 1,
              'Expected exactly one used ticket and one check-in')
        print('PASS simultaneous scans: one check-in')

        db.execute('''insert into public.seat_requests(id, event_id, organizer_id, quantity, reason)
                      values (%s, %s, %s, 2, 'Additional seats are needed')''',
                   (SEAT_REQUEST, FULL_EVENT, ORGANIZER))
        decision = 'select public.decide_seat_request(%s, true)'
        _, second = overlap(db, 'seat-decision', ADMIN, decision, (SEAT_REQUEST,),
                            ADMIN, decision, (SEAT_REQUEST,))
        expect_error(second, 'request already decided')
        check(event_counts(db, FULL_EVENT) == ('approved', 3, 1, 0, 1, 1, 1),
              'A seat decision changed capacity more than once')
        check(db.execute("select status from public.seat_requests where id = %s", (SEAT_REQUEST,)).fetchone()[0] == 'approved',
              'Seat request was not approved')
        check(db.execute("select count(*) from public.audit_records where affected_id = %s and action = 'seat_request_approved'",
                         (SEAT_REQUEST,)).fetchone()[0] == 1, 'Expected exactly one approval audit record')
        print('PASS duplicate seat decisions: capacity increases once')

        cancel = 'select public.cancel_event(%s)'
        _, second = overlap(db, 'cancel-first', ORGANIZER, cancel, (CANCEL_FIRST_EVENT,),
                            ATTENDEE, register, (CANCEL_FIRST_EVENT,))
        expect_error(second, 'event is not open for registration')
        check(event_counts(db, CANCEL_FIRST_EVENT) == ('cancelled', 2, 0, 0, 0, 0, 0),
              'Registration was accepted after cancellation')
        print('PASS cancellation before registration: no ticket issued')

        _, second = overlap(db, 'register-first', ATTENDEE, register, (REGISTER_FIRST_EVENT,),
                            ORGANIZER, cancel, (REGISTER_FIRST_EVENT,))
        expect_value(second)
        check(event_counts(db, REGISTER_FIRST_EVENT) == ('cancelled', 2, 1, 0, 1, 1, 1),
              'Cancellation after registration left inconsistent counts')
        check(db.execute("select status from public.tickets where event_id = %s", (REGISTER_FIRST_EVENT,)).fetchone()[0] == 'invalidated',
              'Cancellation failed to invalidate the ticket')
        check(db.execute("select count(*) from public.notifications where related_event_id = %s and type = 'event_cancelled'",
                         (REGISTER_FIRST_EVENT,)).fetchone()[0] == 1, 'Expected one cancellation notice')
        print('PASS registration before cancellation: ticket invalidated')

        # Both requests claim the same synthetic device concurrently. The
        # second must wait even if no profile owned the token before the first.
        token = 'synthetic-concurrent-device-token-123456789'
        bind = 'select public.bind_push_token(%s, %s)'
        _, second = overlap(db, 'push-token', ATTENDEE, bind, (ATTENDEE, token),
                            SECOND_ATTENDEE, bind, (SECOND_ATTENDEE, token))
        expect_value(second)
        owners = db.execute('select id from public.profiles where fcm_token = %s', (token,)).fetchall()
        check([str(row[0]) for row in owners] == [SECOND_ATTENDEE],
              f'Concurrent push token claims left an incorrect owner count: {len(owners)}')
        print('PASS concurrent push token claims: only the last claimant owns the token')

        source = '50000000-0000-0000-0000-000000000001'
        claim_a = '50000000-0000-0000-0000-000000000002'
        claim_b = '50000000-0000-0000-0000-000000000003'
        claim = 'select public.claim_delivery(%s, %s, %s)'
        first, second = overlap(db, 'delivery-claim', ADMIN, claim, ('push', source, claim_a),
                                ADMIN, claim, ('push', source, claim_b),
                                role_a='service_role', role_b='service_role')
        check(first == 'claimed' and expect_value(second) == 'busy',
              f'Concurrent webhook claims were not serialized: {first}, {second}')
        with session(ADMIN, 'ep-delivery-complete', role='service_role') as service:
            finish = 'select public.finish_delivery(%s, %s, %s, %s, %s, %s)'
            check(service.execute(finish, ('push', source, claim_b, 'sent', None, 200)).fetchone()[0] is False,
                  'Another worker could finish a claim it did not own')
            check(service.execute(finish, ('push', source, claim_a, 'sent', None, 200)).fetchone()[0] is True,
                  'The claim owner could not record the accepted delivery')
            check(service.execute(claim, ('push', source, claim_b)).fetchone()[0] == 'sent',
                  'A completed delivery could be claimed again')
        check(db.execute("select count(*) from public.delivery_attempts where channel = 'push' and source_id = %s and outcome = 'sent'", (source,)).fetchone()[0] == 1,
              'Expected exactly one recorded accepted delivery')
        print('PASS concurrent webhook claims: one owner, one recorded acceptance')


if __name__ == '__main__':
    main()
