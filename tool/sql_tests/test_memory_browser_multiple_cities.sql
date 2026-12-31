-- Run only against a fresh disposable database.
\set ON_ERROR_STOP on
create role anon;
create role authenticated;
create role service_role;
create schema auth;
create function auth.uid() returns uuid language sql as $$
  select '00000000-0000-4000-8000-000000000001'::uuid
$$;
grant usage on schema auth to authenticated;
create function public.life_pilot_user_email() returns text language sql as $$
  select 'memory-test@example.test'::text
$$;
create table public.memory_trace(
  id text primary key, account text, name text, country text, city text,
  location text, type text, unit text, start_date date, end_date date,
  start_time time, end_time time, is_free boolean, is_outdoor boolean,
  age_min integer, age_max integer, price_min numeric, price_max numeric,
  master_url text, map_lat numeric, map_lng numeric, description text,
  master_graph_url text, sub_events jsonb, thumbnail_base64 text
);
grant select on public.memory_trace to authenticated;
\ir ../../supabase/migrations/20270116000100_memory_browser_multiple_cities.sql

begin;
insert into public.memory_trace(id, account, name, city, start_date, thumbnail_base64) values
  ('taipei', 'memory-test@example.test', 'Museum Taipei', '臺北市', '2026-12-08', 'thumb'),
  ('new-taipei', 'memory-test@example.test', 'Museum New Taipei', '新北市', '2026-12-07', null),
  ('taichung', 'memory-test@example.test', 'Museum Taichung', '台中市', '2026-12-09', null),
  ('before', 'memory-test@example.test', 'Museum Before', '新北市', '2026-11-01', null),
  ('unmatched', 'memory-test@example.test', 'Park', '新北市', '2026-12-09', null),
  ('other', 'other@example.test', 'Museum Other', '新北市', '2026-12-09', null);

set local role authenticated;
do $$
declare
  p jsonb;
  q jsonb;
begin
  p := public.get_my_memory_browser_thumbnail_page_for_cities(
    'memory-test@example.test', '[{"text":"museum"}]', '{}',
    '2026-12-01', null, array['台北','新北'], 1, 0
  );
  q := public.get_my_memory_browser_thumbnail_page_for_cities(
    'memory-test@example.test', '[{"text":"museum"}]', '{}',
    '2026-12-01', null, array['台北','新北'], 1, 1
  );
  if p->'events'->0->>'id' is distinct from 'taipei'
     or p->'events'->0->>'master_graph_url' is distinct from 'thumb'
     or p->>'has_more' is distinct from 'true'
     or p->'city_counts' is distinct from '{"台北":1,"新北":1,"台中":1}'::jsonb
     or q->'events'->0->>'id' is distinct from 'new-taipei'
     or q->>'has_more' is distinct from 'false'
     or q->'city_counts' is distinct from '{}'::jsonb then
    raise exception 'Unexpected multi-city pagination: %, %', p, q;
  end if;
  begin
    perform public.get_my_memory_browser_thumbnail_page_for_cities(
      'other@example.test', '[]', '{}', null, null, array['新北'], 10, 0
    );
    raise exception 'Another account was readable';
  exception when insufficient_privilege then null;
  end;
end $$;
rollback;
