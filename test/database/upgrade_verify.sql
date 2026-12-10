-- Check representative legacy data, private poster conversion and new grants.
do $$ begin
  if (select public from storage.buckets where id = 'posters') then
    raise exception 'upgrade left poster bucket public';
  end if;
  if (select poster_url from public.events where id = '90000000-0000-0000-0000-000000000002')
       <> '90000000-0000-0000-0000-000000000002/poster.jpg' then
    raise exception 'legacy poster path was not converted';
  end if;
  if not (select push_enabled and email_enabled from public.profiles
          where id = '90000000-0000-0000-0000-000000000001') then
    raise exception 'notification preference defaults were not added';
  end if;
  if (select count(*) from public.notifications where id = '90000000-0000-0000-0000-000000000003') <> 1 then
    raise exception 'remaining legacy reminder was not preserved';
  end if;
  if not has_column_privilege('authenticated', 'public.profiles', 'push_enabled', 'UPDATE') then
    raise exception 'preference update grant missing';
  end if;
  if (select fcm_token from public.profiles where id = '90000000-0000-0000-0000-000000000001')
       <> 'synthetic-legacy-shared-token-123456789' then
    raise exception 'reconciled legacy token was not preserved';
  end if;
  if has_column_privilege('authenticated', 'public.profiles', 'fcm_token', 'UPDATE')
     or has_table_privilege('authenticated', 'public.events', 'DELETE') then
    raise exception 'privacy and event-integrity privileges not applied';
  end if;
  if to_regclass('public.uq_profiles_fcm_token') is null then
    raise exception 'push token uniqueness index missing';
  end if;
end $$;
select 'legacy upgrade fixture checks passed' as result;
