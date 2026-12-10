-- Server-only delivery-claim behavior in a disposable PostgreSQL fixture.
\set ON_ERROR_STOP on
insert into public.delivery_attempts(channel, source_id, outcome)
  values ('email', '60000000-0000-0000-0000-000000000001', 'sent');
set role service_role;
do $$ declare result text; finished boolean; begin
  result := public.claim_delivery('email', '60000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000002');
  if result <> 'sent' then raise exception 'pre-upgrade accepted delivery was not honored'; end if;

  result := public.claim_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000004');
  if result <> 'claimed' then raise exception 'first delivery claim failed'; end if;
  result := public.claim_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000005');
  if result <> 'busy' then raise exception 'live delivery claim was not protected'; end if;
  finished := public.finish_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000005', 'sent', null, 200);
  if finished then raise exception 'non-owner completed a delivery'; end if;
  finished := public.finish_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000004', 'failed', 'synthetic_failure', 503);
  if not finished then raise exception 'failure could not be recorded'; end if;
  result := public.claim_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000005');
  if result <> 'claimed' then raise exception 'failed delivery could not be retried'; end if;
  finished := public.finish_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000005', 'sent', null, 200);
  if not finished then raise exception 'successful retry could not be recorded'; end if;
  result := public.claim_delivery('email', '60000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000004');
  if result <> 'sent' then raise exception 'successful delivery could be reclaimed'; end if;
end $$;
select public.claim_delivery('push', '60000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000007');
reset role;
-- Simulate an expired lease; no real waiting or external delivery is involved.
update public.delivery_claims set lease_until = clock_timestamp() - interval '1 second'
  where channel = 'push' and source_id = '60000000-0000-0000-0000-000000000006';
set role service_role;
do $$ declare result text; finished boolean; begin
  result := public.claim_delivery('push', '60000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000008');
  if result <> 'claimed' then raise exception 'expired claim was not recoverable'; end if;
  finished := public.finish_delivery('push', '60000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000007', 'sent', null, 200);
  if finished then raise exception 'expired claim owner could finish the new claim'; end if;
  finished := public.finish_delivery('push', '60000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000008', 'skipped', 'synthetic_skip', null);
  if not finished then raise exception 'new claim owner could not record skip'; end if;
end $$;
reset role;
do $$ begin
  if has_function_privilege('anon', 'public.claim_delivery(text,uuid,uuid)', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.claim_delivery(text,uuid,uuid)', 'EXECUTE')
     or has_function_privilege('authenticated', 'public.finish_delivery(text,uuid,uuid,text,text,integer)', 'EXECUTE') then
    raise exception 'ordinary client can access server-only delivery claims';
  end if;
  if has_table_privilege('authenticated', 'public.delivery_claims', 'SELECT') then
    raise exception 'ordinary client can read delivery claims';
  end if;
  if (select count(*) from public.delivery_attempts where source_id = '60000000-0000-0000-0000-000000000003') <> 2 then
    raise exception 'failure and successful retry were not both recorded';
  end if;
end $$;
select 'delivery claim fixture checks passed' as result;
