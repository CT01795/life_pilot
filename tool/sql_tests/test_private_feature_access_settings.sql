-- Run only against a fresh disposable database.
\set ON_ERROR_STOP on
\ir test_family_handbook_account_restriction.sql

create role service_role;
alter table auth.users add column is_anonymous boolean default false,
  add column email_confirmed_at timestamptz default now(),
  add column banned_until timestamptz;
create function auth.role() returns text language sql stable as $$
  select auth.jwt()->>'role'
$$;
create table public.stock_date(day date primary key);
grant select on public.stock_date to authenticated, anon;
alter table public.stock_date enable row level security;
create policy stock_fixture_read on public.stock_date for select to authenticated, anon using (true);
insert into public.stock_date values ('2026-12-30');
create function public.life_pilot_is_admin() returns boolean language sql stable as $$
  select auth.jwt()->'app_metadata'->>'role' = 'admin'
$$;
create function public.get_stock_futures_comparison(p_day date, p_lookback_days integer default 14)
returns jsonb language sql as $$ select jsonb_build_object('fixture', p_day) $$;
\ir ../../supabase/migrations/20261228000100_launch_admin_stock_and_import.sql
\ir ../../supabase/migrations/20270115000100_private_feature_access_settings.sql

begin;
insert into public.family_handbook_vaults values
  ('00000000-0000-4000-8000-000000000001', '{"vault":"owner","version":"v1","salt":"synthetic","proof":"synthetic"}'),
  ('00000000-0000-4000-8000-000000000002', '{"vault":"other","version":"v1","salt":"synthetic","proof":"synthetic"}');
insert into auth.users (id,email,raw_app_meta_data) values
  ('00000000-0000-4000-8000-000000000003', 'member@example.test', '{}');

set local role authenticated;
set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000002","email":"other-admin@example.test","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_stock() or public.can_access_private_family_handbook()
      or exists (select from public.stock_date)
      or public.get_private_feature_access()->>'manage_access' <> 'false' then
    raise exception 'Another admin was granted private access by default';
  end if;
  begin
    perform public.get_stock_futures_comparison('2026-12-30');
    raise exception 'Another admin could call stock RPC';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.set_private_feature_admin_access('stock', true);
    raise exception 'Another admin changed private access';
  exception when insufficient_privilege then null;
  end;
end $$;

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000001","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
do $$ begin
  if not public.can_access_private_stock() or not public.can_access_private_family_handbook()
      or not exists (select from public.stock_date)
      or public.get_private_feature_access()->>'manage_access' <> 'true' then
    raise exception 'Configured owner could not access both features';
  end if;
  perform public.set_private_feature_admin_access('stock', true);
end $$;

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000002","email":"other-admin@example.test","app_metadata":{"role":"admin"}}';
do $$ begin
  if not public.can_access_private_stock() or public.can_access_private_family_handbook()
      or not exists (select from public.stock_date)
      or public.get_stock_futures_comparison('2026-12-30')->>'fixture' <> '2026-12-30' then
    raise exception 'Stock setting did not independently grant both stock paths';
  end if;
end $$;

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000001","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
select public.set_private_feature_admin_access('handbook', true);
select public.set_private_feature_admin_access('stock', false);

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000002","email":"other-admin@example.test","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_stock() or not public.can_access_private_family_handbook()
      or (select count(*) from public.family_handbook_vaults) <> 1
      or public.read_my_family_handbook_snapshot()->'header'->>'vault' <> 'other' then
    raise exception 'Handbook grant did not preserve account ownership';
  end if;
end $$;

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000003","email":"member@example.test","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_stock() or public.can_access_private_family_handbook() then
    raise exception 'Stale admin claim granted access';
  end if;
end $$;

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000002","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_family_handbook()
      or public.get_private_feature_access() <> '{}'::jsonb then
    raise exception 'Mismatched email claim granted access';
  end if;
end $$;

set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000001","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
select public.set_private_feature_admin_access('handbook', false);
set local request.jwt.claims = '{"role":"authenticated","sub":"00000000-0000-4000-8000-000000000002","email":"other-admin@example.test","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_family_handbook()
      or public.read_my_family_handbook_snapshot() is not null then
    raise exception 'Handbook was still readable after revocation';
  end if;
end $$;

set local role anon;
set local request.jwt.claims = '{"role":"anon"}';
do $$ begin
  if exists (select from public.stock_date)
      or has_function_privilege('public.get_private_feature_access()', 'EXECUTE') then
    raise exception 'Anonymous role can access private functionality';
  end if;
end $$;
rollback;
