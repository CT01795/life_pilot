\set ON_ERROR_STOP on
-- Run only against an empty disposable PostgreSQL database.
do $$ begin
  if not exists(select from pg_roles where rolname='anon') then create role anon; end if;
  if not exists(select from pg_roles where rolname='authenticated') then create role authenticated; end if;
end $$;
create schema auth;
grant usage on schema auth to authenticated;
create table auth.users (id uuid primary key, email text);
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('test.uid', true),'')::uuid
$$;
create function public.life_pilot_user_email() returns text language sql stable as $$
  select coalesce(current_setting('test.email', true),'')
$$;
create function public.life_pilot_plan_limit(text) returns bigint language sql stable as $$ select 2::bigint $$;
create function public.life_pilot_has_plan_configuration(text) returns boolean language sql stable as $$ select true $$;
create function public.life_pilot_is_admin() returns boolean language sql stable as $$ select false $$;
create function public.get_quota_free_period() returns table(is_active boolean) language sql stable as $$ select false $$;
create table public.calendar_events (
  id text, account text, name text, start_date timestamptz, end_date timestamptz,
  start_time text, end_time text, country text, city text, location text, type text,
  description text, master_url text, sub_events jsonb, map_lat float8,map_lng float8,
  is_holiday boolean, is_completed boolean,is_free boolean,primary key(id,account)
);
alter table public.calendar_events enable row level security;
grant select, update, delete on public.calendar_events to authenticated;
create policy owner_writes on public.calendar_events for all to authenticated
  using (account = public.life_pilot_user_email());

create table public.calendar_share_invitations (
  id uuid primary key default gen_random_uuid(),shared_by text,invited_email text,
  status text,updated_at timestamptz
);
create table public.calendar_share_events (invitation_id uuid,event_id text);
create function public.life_pilot_my_usage(text) returns bigint language sql stable security definer as $$
  select count(*) from public.calendar_share_invitations where shared_by=public.life_pilot_user_email()
    and status in ('pending','accepted')
$$;
create function public.life_pilot_raise_if_quota_reached(text) returns void language plpgsql as $$
begin
  if public.life_pilot_my_usage($1) >= public.life_pilot_plan_limit($1) then
    raise exception 'quota';
  end if;
end;
$$;
create function public.life_pilot_enforce_calendar_share_quota() returns trigger language plpgsql as $$ begin return new; end; $$;
create trigger calendar_share_quota before insert or update of status on public.calendar_share_invitations
for each row execute function public.life_pilot_enforce_calendar_share_quota();
create function public.get_my_calendar_sharing_summary() returns jsonb language sql as $$ select '{"invitations":[]}'::jsonb $$;
create function public.get_or_create_my_dashboard_core(text,timestamptz,timestamptz) returns jsonb language sql as $$ select '{}'::jsonb $$;
create function public.get_my_ledger_home_snapshots(timestamptz,timestamptz,timestamptz,timestamptz) returns jsonb language sql as $$ select '{}'::jsonb $$;
create function public.delete_cloud_records_after_local_copy(jsonb) returns integer language sql as $$ select 0 $$;

\ir ../../supabase/migrations/20261219000100_whole_calendar_editor_invites.sql
insert into auth.users values
 ('10000000-0000-0000-0000-000000000001','owner@example.test'),
 ('10000000-0000-0000-0000-000000000002','editor@example.test'),
 ('10000000-0000-0000-0000-000000000003','reader@example.test'),
 ('10000000-0000-0000-0000-000000000004','outsider@example.test');
insert into public.calendar_events(id,account,name,start_date,end_date,country,is_holiday) values
 ('same','owner@example.test','Owner schedule','2026-12-20','2026-12-20','TW',false),
 ('same','outsider@example.test','Private schedule','2026-12-20','2026-12-20','TW',false),
 ('holiday','owner@example.test','Holiday','2026-12-20','2026-12-20','TW',true);
select set_config('test.uid','10000000-0000-0000-0000-000000000001',false);
select set_config('test.email','owner@example.test',false);
insert into public.calendar_share_invitations(shared_by,invited_email,status)
values ('owner@example.test','reader@example.test','accepted');
insert into public.calendar_share_events select id,'same' from public.calendar_share_invitations;
set role authenticated;
select public.invite_calendar_editors(array['editor@example.test']);
do $$ begin
  if (public.get_my_calendar_sharing_panel()->'share_usage'->>'used')::int <> 2 then
    raise exception 'Both scopes must count against the quota';
  end if;
  begin
    perform public.invite_calendar_editors(array['outsider@example.test']);
    raise exception 'Quota must block the third share' using errcode='XX000';
  exception when raise_exception then
    if sqlerrm <> 'quota' then raise; end if;
  end;
end; $$;
reset role;
insert into public.calendar_events(id,account,name,start_date,end_date,country,is_holiday)
values ('later','owner@example.test','Created later','2026-12-21','2026-12-21','TW',false);
select set_config('test.uid','10000000-0000-0000-0000-000000000003',false);
select set_config('test.email','reader@example.test',false);
set role authenticated;
do $$ begin
  if exists(select 1 from public.get_my_editable_calendar_events('2026-12-20','2026-12-22')) then
    raise exception 'Single-event reader unexpectedly has whole-calendar read access';
  end if;
  begin
    perform public.mutate_shared_calendar_event('owner@example.test','same',null);
    raise exception 'Single-event reader unexpectedly deleted a row';
  exception when insufficient_privilege then null;
  end;
end; $$;
select set_config('test.uid','10000000-0000-0000-0000-000000000002',false);
select set_config('test.email','editor@example.test',false);
do $$ declare v_id uuid := (jsonb_path_query_first(public.get_my_calendar_sharing_panel()->'invitations', '$[*] ? (@.whole_calendar == true)')->>'id')::uuid;
begin
  if exists(select 1 from public.get_my_editable_calendar_events('2026-12-20','2026-12-22')) then
    raise exception 'Pending invite unexpectedly exposes events';
  end if;
  perform public.respond_calendar_editor_invitation(v_id,true);
  if (select count(*) from public.get_my_editable_calendar_events('2026-12-20','2026-12-22')) <> 2 then
    raise exception 'Accepted invite must see existing and future events, not holidays or other owners';
  end if;
  if jsonb_array_length(public.get_or_create_my_dashboard_core_v2(
      'editor@example.test','2026-12-01','2027-01-01','2026-12-20','2026-12-21')->'today_events') <> 2 then
    raise exception 'Dashboard must see the same accepted scope';
  end if;
  if public.mutate_shared_calendar_event('owner@example.test','same',
      '{"name":"Updated","start_date":"2026-12-20","country":"TW","id":"new","account":"editor@example.test"}'
    )->>'account' <> 'owner@example.test' then
    raise exception 'Edit must retain the original owner';
  end if;
  begin
    perform public.mutate_shared_calendar_event('outsider@example.test','same',null);
    raise exception 'Editor unexpectedly deleted another owner''s event';
  exception when insufficient_privilege then null;
  end;
  perform public.mutate_shared_calendar_event('owner@example.test','later',null);
end; $$;
select set_config('test.uid','10000000-0000-0000-0000-000000000001',false);
select set_config('test.email','owner@example.test',false);
select public.revoke_calendar_editor_invitation((jsonb_path_query_first(public.get_my_calendar_sharing_panel()->'invitations', '$[*] ? (@.whole_calendar == true)')->>'id')::uuid);
select set_config('test.uid','10000000-0000-0000-0000-000000000002',false);
select set_config('test.email','editor@example.test',false);
do $$ begin
  if exists(select 1 from public.get_my_editable_calendar_events('2026-12-20','2026-12-22')) then
    raise exception 'Revoked grant unexpectedly retains read access';
  end if;
  begin
    perform public.mutate_shared_calendar_event('owner@example.test','same',
      '{"name":"Edit after revocation","start_date":"2026-12-20","country":"TW"}');
    raise exception 'Revoked editor unexpectedly edited a row';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.mutate_shared_calendar_event('owner@example.test','same',null);
    raise exception 'Revoked editor unexpectedly deleted a row';
  exception when insufficient_privilege then null;
  end;
end; $$;
reset role;
do $$ begin
  if (select name from public.calendar_events where id='same' and account='owner@example.test') <> 'Updated'
     or (select name from public.calendar_events where id='same' and account='outsider@example.test') <> 'Private schedule'
     or not exists(select 1 from public.calendar_share_events where event_id='same')
     or exists(select 1 from public.calendar_events where id='later') then
    raise exception 'Unexpected calendar mutation or legacy share change';
  end if;
  if has_function_privilege('anon','public.mutate_shared_calendar_event(text,text,jsonb)','execute') then
    raise exception 'Anonymous execution is not allowed';
  end if;
  if has_function_privilege('authenticated','public.get_my_calendar_editor_invitations()','execute') then
    raise exception 'The internal editor-invitation lookup must go through the panel';
  end if;
end; $$;
