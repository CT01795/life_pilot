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

-- An author can read and edit their own drafts under the base policies,
-- while the restrictive reuse policy also checks the resulting row.
grant usage on schema auth to anon;
grant select on public.recommended_events, public.recommended_attractions to anon;
create policy anon_published on public.recommended_events for select to anon
  using (is_approved is true);
create policy anon_published on public.recommended_attractions for select to anon
  using (is_approved is true);
do $$
declare relation text;
begin
  foreach relation in array array['recommended_events','recommended_attractions'] loop
    execute format(
      'create policy owner_read on public.%I for select to authenticated
       using (auth.uid() is not null and lower(btrim(account)) = lower(btrim(auth.jwt()->>''email'')))', relation);
    execute format(
      'create policy owner_save_draft on public.%I for update to authenticated
       using (auth.uid() is not null and lower(btrim(account)) = lower(btrim(auth.jwt()->>''email'')))
       with check (auth.uid() is not null and lower(btrim(account)) = lower(btrim(auth.jwt()->>''email'')) and is_approved is not true)',
      relation);
  end loop;
end $$;

-- Exercise both recommendation tables with the same synthetic accounts.
insert into public.recommended_events(id,account,source,name,description,is_approved) values
  ('author-revision','Owner@Example.Test','https://example.test/source','Owner event','Original event text',false);
insert into public.recommended_attractions(id,account,source,name,description,is_approved) values
  ('author-revision','Owner@Example.Test','https://example.test/source','Owner place','Original place text',false);
set role authenticated;
select public.admin_set_recommendation_reuse_permission('event','author-revision','Original permission','Original credit');
select public.admin_set_recommendation_reuse_permission('place','author-revision','Original permission','Original credit');
update public.recommended_events set is_approved=true where id='author-revision';
update public.recommended_attractions set is_approved=true where id='author-revision';
select set_config('test.uid','10000000-0000-0000-0000-000000000003',false),
       set_config('test.email','reader@example.test',false),
       set_config('test.admin','no',false);
select public.submit_recommendation_moderation('event','author-revision','copyright');
select public.submit_recommendation_moderation('place','author-revision','copyright');

select set_config('test.uid','10000000-0000-0000-0000-000000000002',false),
       set_config('test.email','owner@example.test',false);
do $$
declare relation text;
begin
  foreach relation in array array['recommended_events','recommended_attractions'] loop
    begin
      execute format('update public.%I set description=$1 where id=$2', relation)
        using 'The old policy rejects this revision','author-revision';
      raise exception 'Expected the legacy visibility policy to reject %', relation;
    exception when insufficient_privilege then
      if position('launch_recommendation_visibility' in sqlerrm)=0 then raise; end if;
    end;
  end loop;
end $$;
reset role;

\ir ../../supabase/migrations/20261231000100_allow_authors_to_save_unpublished_recommendations.sql

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
set role authenticated;
select public.admin_set_recommendation_posting_suspension('10000000-0000-0000-0000-000000000002',true);
select set_config('test.uid','10000000-0000-0000-0000-000000000002',false),
       set_config('test.email','owner@example.test',false),
       set_config('test.admin','no',false);
do $$
declare relation text;
begin
  foreach relation in array array['recommended_events','recommended_attractions'] loop
    begin
      execute format('update public.%I set description=$1 where id=$2', relation)
        using 'A suspended author must not save this','author-revision';
      raise exception 'Suspended author unexpectedly saved %', relation;
    exception when insufficient_privilege then
      if sqlerrm <> 'recommendation_posting_suspended' then raise; end if;
    end;
  end loop;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
select public.admin_set_recommendation_posting_suspension('10000000-0000-0000-0000-000000000002',false);
select set_config('test.uid','10000000-0000-0000-0000-000000000002',false),
       set_config('test.email','  OWNER@example.test  ',false),
       set_config('test.admin','no',false);
do $$
declare relation text; saved record;
begin
  foreach relation in array array['recommended_events','recommended_attractions'] loop
    execute format('update public.%I set description=$1 where id=$2 returning description,is_approved,source', relation)
      into strict saved using 'Updated by the restored author','author-revision';
    if saved.description <> 'Updated by the restored author'
      or saved.is_approved is distinct from false
      or saved.source is distinct from 'https://example.test/source' then
      raise exception 'The author edit must save an unpublished imported draft in %', relation;
    end if;
    begin
      execute format('update public.%I set source=null,is_approved=true where id=$1', relation)
        using 'author-revision';
      raise exception 'Author unexpectedly published %', relation;
    exception when insufficient_privilege then
      if sqlerrm <> 'recommendation_report_requires_review' then raise; end if;
    end;
  end loop;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
do $$
declare row record; pending_count integer := 0;
begin
  for row in select * from public.admin_list_recommendation_reports() q where q.item_id='author-revision' loop
    pending_count := pending_count + 1;
    begin
      perform public.admin_republish_reported_recommendation(row.id);
      raise exception 'Old permission unexpectedly republished %', row.kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
    end;
    if not exists(select 1 from public.admin_list_recommendation_reports() q where q.id=row.id) then
      raise exception 'A rejected publication dismissed the report for %', row.kind;
    end if;
    perform public.admin_set_recommendation_reuse_permission(row.kind,'author-revision','Revised permission','Revised credit');
    if not exists(select 1 from public.admin_list_recommendation_reports() q where q.id=row.id) then
      raise exception 'Recording permission dismissed the report for %', row.kind;
    end if;
  end loop;
  if pending_count <> 2 then raise exception 'Expected two pending reports'; end if;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000004',false),
       set_config('test.email','other-reader@example.test',false),
       set_config('test.admin','no',false);
do $$ begin
  if exists(select 1 from public.recommended_events where id='author-revision')
     or exists(select 1 from public.recommended_attractions where id='author-revision') then
    raise exception 'A renewed permission alone made the drafts visible to a different account';
  end if;
end $$;

-- A JWT email without a signed-in subject must not gain draft access.
select set_config('test.uid','',false), set_config('test.email','owner@example.test',false);
do $$ begin
  if exists(select 1 from public.recommended_events where id='author-revision')
     or exists(select 1 from public.recommended_attractions where id='author-revision') then
    raise exception 'An email claim without a signed-in subject exposed the drafts';
  end if;
end $$;
reset role;
set role anon;
do $$ begin
  if exists(select 1 from public.recommended_events where id='author-revision')
     or exists(select 1 from public.recommended_attractions where id='author-revision') then
    raise exception 'Anonymous access exposed the drafts';
  end if;
end $$;
reset role;
set role authenticated;
select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
select public.admin_republish_reported_recommendation(q.id)
from public.admin_list_recommendation_reports() q where q.item_id='author-revision';
do $$ begin
  if exists(select 1 from public.admin_list_recommendation_reports() q where q.item_id='author-revision') then
    raise exception 'Successful publication left a report pending';
  end if;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000004',false),
       set_config('test.email','other-reader@example.test',false),
       set_config('test.admin','no',false);
do $$ begin
  if not exists(select 1 from public.recommended_events where id='author-revision' and is_approved and description='Updated by the restored author')
     or not exists(select 1 from public.recommended_attractions where id='author-revision' and is_approved and description='Updated by the restored author') then
    raise exception 'The reviewed revision is not visible to a different account';
  end if;
end $$;
reset role;
