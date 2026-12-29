\set ON_ERROR_STOP on
-- Run only against an empty, disposable PostgreSQL database.
do $$ begin
  if not exists(select from pg_roles where rolname='anon') then create role anon; end if;
  if not exists(select from pg_roles where rolname='authenticated') then create role authenticated; end if;
  if not exists(select from pg_roles where rolname='service_role') then create role service_role; end if;
end $$;
create schema auth;
create table auth.users(id uuid primary key, email text);
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('test.uid', true), '')::uuid
$$;
create function auth.jwt() returns jsonb language sql stable as $$
  select jsonb_build_object('email', current_setting('test.email', true))
$$;
create function public.life_pilot_is_admin() returns boolean language sql stable as $$
  select coalesce(current_setting('test.admin', true) = 'yes', false)
$$;
grant usage on schema auth to authenticated;

create table public.recommended_events (
  id text primary key, account text, source text, name text, description text,
  master_url text, master_graph_url text, sub_events jsonb, is_approved boolean,
  start_date date, end_date date, start_time text, end_time text,
  country text, city text, location text, type text, is_free boolean
);
create table public.recommended_attractions (like public.recommended_events including all);
alter table public.recommended_events enable row level security;
alter table public.recommended_attractions enable row level security;
grant select, update on public.recommended_events, public.recommended_attractions to authenticated;
create policy reader on public.recommended_events for select to authenticated
  using (is_approved or public.life_pilot_is_admin());
create policy reader on public.recommended_attractions for select to authenticated
  using (is_approved or public.life_pilot_is_admin());
create policy admin_update on public.recommended_events for update to authenticated
  using (public.life_pilot_is_admin());
create policy admin_update on public.recommended_attractions for update to authenticated
  using (public.life_pilot_is_admin());
create function public.get_home_recommended_events(text,int)
returns setof public.recommended_events language sql stable as $$
  select * from public.recommended_events where is_approved limit $2
$$;
create function public.get_home_recommended_places(text,int)
returns setof public.recommended_attractions language sql stable as $$
  select * from public.recommended_attractions where is_approved limit $2
$$;
insert into auth.users values
  ('10000000-0000-0000-0000-000000000001','admin@example.test'),
  ('10000000-0000-0000-0000-000000000002','owner@example.test'),
  ('10000000-0000-0000-0000-000000000003','reader@example.test'),
  ('10000000-0000-0000-0000-000000000004','other-reader@example.test');

\ir ../../supabase/migrations/20261228000200_recommendation_moderation.sql
\ir ../../supabase/migrations/20261229000100_recommendation_posting_review.sql
insert into public.recommended_events(id,account,source,name,is_approved) values
  ('unknown','owner@example.test','https://example.test/source','Unconfirmed event',true),
  ('confirmed','owner@example.test','https://example.test/source','Confirmed event',true),
  ('manual','owner@example.test',null,'Original event',true);
insert into public.recommended_attractions(id,account,source,name,is_approved) values
  ('unknown','owner@example.test','https://example.test/source','Unconfirmed place',true),
  ('confirmed','owner@example.test','https://example.test/source','Confirmed place',true),
  ('manual','owner@example.test',null,'Original place',true);
select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
set role authenticated;
select public.admin_set_recommendation_reuse_permission('event','confirmed','Test permission','Test credit');
select public.admin_set_recommendation_reuse_permission('place','confirmed','Test permission','Test credit');
reset role;

\ir ../../supabase/migrations/20261230000100_require_reuse_approval_before_publication.sql
insert into public.recommended_events(id,account,source,name,is_approved) values
  ('new-import','owner@example.test','https://example.test/source','New import',true);
set role authenticated;
do $$ begin
  if exists (select 1 from public.recommended_events where id='unknown' and is_approved)
     or exists (select 1 from public.recommended_attractions where id='unknown' and is_approved)
     or exists (select 1 from public.recommended_events where id='new-import' and is_approved) then
    raise exception 'Both old and new unverified rows must be unpublished';
  end if;
  begin
    update public.recommended_events set is_approved=true where id='unknown';
    raise exception 'Unverified event was approved';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
  begin
    update public.recommended_attractions set is_approved=true where id='unknown';
    raise exception 'Unverified attraction was approved';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000003',false),
       set_config('test.email','reader@example.test',false),
       set_config('test.admin','no',false);
do $$ begin
  if (select count(*) from public.recommended_events) <> 2
     or (select count(*) from public.recommended_attractions) <> 2 then
    raise exception 'Only confirmed and original content should be visible';
  end if;
end $$;
select public.submit_recommendation_moderation('event','confirmed','copyright');
select public.submit_recommendation_moderation('place','manual','inappropriate');

select set_config('test.uid','10000000-0000-0000-0000-000000000004',false),
       set_config('test.email','other-reader@example.test',false);
do $$ begin
  if exists(select 1 from public.recommended_events where id='confirmed')
     or exists(select 1 from public.recommended_attractions where id='manual')
     or public.get_home_recommendation_cards('test','test')->'events' @> '[{"id":"confirmed"}]'
     or public.get_home_recommendation_cards('test','test')->'places' @> '[{"id":"manual"}]' then
    raise exception 'A different reader can still see a reported item';
  end if;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
select public.admin_set_recommendation_reuse_permission('place','confirmed',null,null);
update public.recommended_events set name='Changed after approval' where id='confirmed';
do $$ declare v_report uuid := (select id from public.admin_list_recommendation_reports()
  where kind='event' and item_id='confirmed' limit 1);
begin
  if exists(select 1 from public.recommended_attractions where id='confirmed' and is_approved)
     or exists(select 1 from public.recommended_events where id='confirmed' and is_approved) then
    raise exception 'Revoked or stale permission left an item published';
  end if;
  begin
    perform public.admin_republish_reported_recommendation(v_report);
    raise exception 'Re-publication accepted stale permission';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
  if not exists(select 1 from public.admin_list_recommendation_reports() where id=v_report) then
    raise exception 'A failed re-publication must not dismiss its pending report';
  end if;
end $$;
reset role;
