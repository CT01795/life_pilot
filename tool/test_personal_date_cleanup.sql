\set ON_ERROR_STOP on
-- Disposable PostgreSQL database only.
create role anon;
create role authenticated;
create schema auth;
create function auth.uid() returns uuid language sql stable as
$$ select '00000000-0000-0000-0000-000000000001'::uuid $$;
create function public.life_pilot_user_email() returns text language sql stable as
$$ select 'owner@example.test'::text $$;

create table public.calendar_events(id text primary key, account text, start_date date, end_date date);
create table public.memory_trace(id text primary key, account text, start_date timestamptz, end_date timestamptz);
do $$ declare name text; begin
  foreach name in array array['game_user','game_grammar_user','game_sentence_user',
    'game_speaking_user','game_social_user','game_translation_user','game_word_search_user'] loop
    execute format('create table public.%I(id text primary key, owner_id uuid, created_at timestamptz)', name);
  end loop;
end $$;
create table public.accounting_account(id uuid primary key, created_by text);
create table public.point_record_account(like public.accounting_account including all);
create table public.accounting_detail(
  id uuid primary key, account_id uuid, type text, date timestamptz,
  value numeric, currency text, primary_category text, "group" text, description text, event_id text
);
create table public.point_record_detail(
  id uuid primary key, account_id uuid, type text, date timestamptz,
  value bigint, primary_category text, "group" text, description text, event_id text
);
grant usage on schema auth to authenticated;
grant select, update, delete on all tables in schema public to authenticated;

\ir ../supabase/migrations/20261209000100_personal_date_cleanup.sql

insert into public.calendar_events values
  ('delete', 'owner@example.test', '2025-10-01', null),
  ('same-day', 'owner@example.test', '2025-11-01', null),
  ('overlap', 'owner@example.test', '2025-10-01', '2025-11-03'),
  ('other', 'other@example.test', '2025-10-01', null);
insert into public.memory_trace values ('delete', 'owner@example.test', '2025-10-02T05:00:00Z', null);
insert into public.game_user values ('game', auth.uid(), '2025-10-01T05:00:00Z');
insert into public.accounting_account values
  ('10000000-0000-0000-0000-000000000001', 'owner@example.test'),
  ('10000000-0000-0000-0000-000000000002', 'other@example.test');
insert into public.accounting_detail values
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'balance', '2025-10-06T04:00:00Z', 8,'TWD','normal',null,'old',null),
  ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', 'balance', '2025-10-16T04:00:00Z', -3,'TWD','normal',null,'old',null),
  ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000001', 'balance', '2025-10-20T04:00:00Z', 10,'USD','normal',null,'old',null),
  ('20000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000002', 'balance', '2025-10-20T04:00:00Z', 20,'TWD','normal',null,'other',null);
insert into public.point_record_account values
  ('30000000-0000-0000-0000-000000000001', 'owner@example.test');
insert into public.point_record_detail values
  ('40000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','points','2025-10-04T03:00:00Z', 3,'normal',null,'old',null),
  ('40000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001','points','2025-10-14T03:00:00Z', -3,'normal',null,'old',null),
  ('40000000-0000-0000-0000-000000000003','30000000-0000-0000-0000-000000000001','points','2025-10-14T03:00:00Z', 5,'reserved',null,'original opening balance',null);

set role authenticated;
do $$
declare plan jsonb; applied jsonb;
begin
  assert not has_function_privilege('anon','public.my_personal_date_cleanup(date,text,text)','execute');
  plan := public.my_personal_date_cleanup(date '2025-11-01', 'America/Los_Angeles');
  assert (plan->>'reclaimed')::int = 5, plan::text;
  assert (plan->>'monthly')::int = 3, plan::text;
  assert (select count(*) from public.calendar_events) = 4;
  update public.memory_trace set account='owner@example.test' where id='delete';
  begin
    perform public.my_personal_date_cleanup(date '2025-11-01', 'America/Los_Angeles', plan->>'token');
    raise exception 'old preview unexpectedly applied';
  exception when serialization_failure then
    assert sqlerrm = 'personal_date_cleanup_preview_changed';
  end;
  plan := public.my_personal_date_cleanup(date '2025-11-01', 'America/Los_Angeles');
  applied := public.my_personal_date_cleanup(date '2025-11-01', 'America/Los_Angeles', plan->>'token');
  assert applied->'calendar_ids' = '["delete"]'::jsonb;
  assert (select array_agg(id order by id) from public.calendar_events) = array['other','overlap','same-day'];
  assert (select array_agg(value order by value) from public.accounting_detail) = array[5,10,20]::numeric[];
  assert (select array_agg(value order by value) from public.point_record_detail) = array[0,5]::bigint[];
  assert (public.my_personal_date_cleanup(date '2025-11-01','America/Los_Angeles')->>'monthly')::int = 0;
end $$;

reset role;
\ir ../supabase/migrations/20261209000200_personal_date_cleanup_modules.sql
create function public.life_pilot_my_usage(resource text) returns bigint
language sql stable as $$
  select case resource
    when 'calendar_events' then (select count(*) from public.calendar_events where account = public.life_pilot_user_email())
    when 'memory_trace' then (select count(*) from public.memory_trace where account = public.life_pilot_user_email())
    else 0 end;
$$;
\ir ../supabase/migrations/20261209000300_personal_date_cleanup_refresh_scope.sql
insert into public.calendar_events values
  ('selected-calendar', 'owner@example.test', '2025-10-01', null);
insert into public.memory_trace values
  ('selected-memory', 'owner@example.test', '2025-10-02T05:00:00Z', null);
insert into public.game_user values ('selected-game', auth.uid(), '2025-10-01T05:00:00Z');
set role authenticated;
do $$
declare plan jsonb; applied jsonb;
begin
  assert not has_function_privilege('anon','public.my_personal_date_cleanup_v2(date,text,text[],text)','execute');
  begin
    perform public.my_personal_date_cleanup_v2(date '2025-11-01', 'Asia/Taipei', '{}');
    raise exception 'empty selection unexpectedly accepted';
  exception when invalid_parameter_value then null;
  end;
  plan := public.my_personal_date_cleanup_v2(date '2025-11-01', 'Asia/Taipei', array['memories']);
  assert (plan->>'reclaimed')::int = 1, plan::text;
  assert (plan->>'monthly')::int = 0, plan::text;
  assert plan->'changed_modules' = '["memories"]'::jsonb;
  begin
    perform public.my_personal_date_cleanup_v2(date '2025-11-01', 'Asia/Taipei', array['calendar'], plan->>'token');
    raise exception 'preview for a different selection unexpectedly applied';
  exception when serialization_failure then null;
  end;
  applied := public.my_personal_date_cleanup_v2(date '2025-11-01', 'Asia/Taipei', array['memories'], plan->>'token');
  assert applied->'calendar_ids' = '[]'::jsonb;
  assert not exists (select from public.memory_trace where id = 'selected-memory');
  assert exists (select from public.calendar_events where id = 'selected-calendar');
  assert exists (select from public.game_user where id = 'selected-game');
  assert (select array_agg(value order by value) from public.accounting_detail) = array[5,10,20]::numeric[];
  plan := public.my_personal_date_cleanup_v2(date '2025-11-01', 'Asia/Taipei', array['calendar','games']);
  assert (plan->>'reclaimed')::int = 2, plan::text;
  applied := public.my_personal_date_cleanup_v2(date '2025-11-01', 'Asia/Taipei', array['games','calendar'], plan->>'token');
  assert applied->'calendar_ids' = '["selected-calendar"]'::jsonb;
  assert applied->'changed_modules' @> '["calendar","games"]'::jsonb;
  assert not exists (select from public.game_user where id = 'selected-game');
  assert not has_function_privilege('anon','public.get_my_mutated_resource_usage(text)','execute');
  assert public.get_my_mutated_resource_usage('memory_trace') = 0;
  assert public.get_my_mutated_resource_usage('calendar_events') = 2;
  begin
    perform public.get_my_mutated_resource_usage('not_a_resource');
    raise exception 'unsupported usage resource unexpectedly accepted';
  exception when invalid_parameter_value then null;
  end;
end $$;
