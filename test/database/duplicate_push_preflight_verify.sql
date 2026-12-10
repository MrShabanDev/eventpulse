-- A failed upgrade must roll back without choosing either synthetic owner.
do $$ begin
  if (select count(*) from public.profiles where fcm_token = 'synthetic-legacy-shared-token-123456789') <> 2 then
    raise exception 'push-token preflight changed legacy token data';
  end if;
  if to_regclass('public.uq_profiles_fcm_token') is not null then
    raise exception 'push-token preflight left a partial index';
  end if;
  if (select count(*) from public.events where id = '90000000-0000-0000-0000-000000000002') <> 1 then
    raise exception 'push-token preflight damaged the legacy event';
  end if;
end $$;
