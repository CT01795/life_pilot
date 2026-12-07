\set ON_ERROR_STOP on
-- Run only in a disposable, empty PostgreSQL database.
create schema auth;
create role anon;
create role authenticated;
create role service_role;
create function auth.uid() returns uuid language sql stable as
  $$ select '00000000-0000-0000-0000-000000000001'::uuid $$;
create function public.life_pilot_user_email() returns text language sql stable as
  $$ select 'alice@example.test'::text $$;
create table public.memory_trace (
  id uuid primary key default gen_random_uuid(), account text not null,
  start_date date, end_date date, start_time time, city text,
  location text, name text, type text, description text, unit text,
  is_free boolean, is_outdoor boolean, age_min numeric, age_max numeric,
  price_min numeric, price_max numeric, sub_events jsonb
);
create table public.accounting_account (id uuid, is_valid boolean, created_by text);
create table public.point_record_account (like public.accounting_account);
create table public.accounting_detail (
  id uuid, account_id uuid, type text, value numeric, primary_category text, date timestamptz
);
create table public.point_record_detail (like public.accounting_detail);

\ir ../supabase/migrations/20261207000100_exclude_reserved_ledger_entry_defaults.sql
\ir ../supabase/migrations/20261207000200_memory_browser_page.sql

grant usage on schema auth to authenticated;
grant select on public.memory_trace to authenticated;
insert into public.memory_trace
  (account, start_date, end_date, city, name, is_free, age_min, age_max, sub_events)
values
  ('alice@example.test','2026-12-07',null,'臺北市','Trip',true,20,25,'[]'),
  ('alice@example.test','2026-12-01','2026-12-05','Taipei City','Base',false,30,35,
   '[{"name":"Trip","is_free":true,"age_min":18,"age_max":22}]'),
  ('alice@example.test','2026-11-29',null,'臺中市','Trip',true,20,25,null),
  ('alice@example.test',null,null,null,'Trip',true,20,25,null),
  ('other@example.test','2026-12-07',null,'臺北市','Other owner',true,20,25,null);
insert into public.accounting_account values ('00000000-0000-0000-0000-000000000002', true, 'alice@example.test');
insert into public.accounting_detail values
  (gen_random_uuid(),'00000000-0000-0000-0000-000000000002','balance',2,'food','2026-12-01'),
  (gen_random_uuid(),'00000000-0000-0000-0000-000000000002','balance',-1,'reserved','2026-12-07');
do $$
begin
  if public.get_my_ledger_entry_defaults(
    'alice@example.test', '00000000-0000-0000-0000-000000000002', null
  ) #>> '{accounting,primary_category}' is distinct from 'food' then
    raise exception 'reserved ledger category used for the draft';
  end if;
end $$;

set role authenticated;
do $$
declare
  r jsonb;
  terms jsonb := '[{"text":"trip"},{"text":"free"},{"text":"21y","age_min":21,"age_max":21}]';
begin
  r := public.get_my_memory_browser_page('alice@example.test',terms,'{"free":"free"}',
    null,null,'台北',1,0);
  if r->'city_counts' is distinct from '{"台北":2,"台中":1}'::jsonb
    or r->>'total' is distinct from '4' or r#>>'{events,0,name}' is distinct from 'Trip'
    or r->>'has_more' is distinct from 'true' then
    raise exception 'invalid first page: %', r;
  end if;
  r := public.get_my_memory_browser_page('alice@example.test',terms,'{"free":"free"}',
    null,null,'台北',1,1);
  if r->'city_counts' is distinct from '{}'::jsonb or r#>>'{events,0,name}' is distinct from 'Base'
     or r->>'has_more' is distinct from 'false' then
    raise exception 'invalid continuation: %', r;
  end if;
  r := public.get_my_memory_browser_page('alice@example.test',terms,'{"free":"free"}',
    '2026-12-04','2026-12-04',null,20,0);
  if r->>'total' is distinct from '1' or r#>>'{events,0,name}' is distinct from 'Base' then
    raise exception 'interval overlap or undated exclusion failed: %', r;
  end if;
  begin
    perform public.get_my_memory_browser_page('other@example.test','[]','{}',null,null,null,1,0);
    raise exception 'accepted another owner';
  exception when insufficient_privilege then
    null;
  end;
end $$;
reset role;
