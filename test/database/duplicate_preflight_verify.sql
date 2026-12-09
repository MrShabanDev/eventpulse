do $$ begin
  if (select count(*) from public.notifications where id in (
    '90000000-0000-0000-0000-000000000003',
    '90000000-0000-0000-0000-000000000004'
  )) <> 2 then
    raise exception 'preflight removed records';
  end if;
end $$;
