\set ON_ERROR_STOP on
-- Run only against an empty, disposable PostgreSQL database.
\ir test_recommendation_versioned_review.sql

-- Import internals are fixtures; no source is enabled or contacted here.
create schema life_pilot_launch_private;
create function auth.role() returns text language sql stable as $$ select 'authenticated'::text $$;
create function life_pilot_launch_private.get_missing_public_event_sources(p_urls text[], p_start_date date)
returns text[] language sql stable as $$ select p_urls $$;
create function life_pilot_launch_private.life_pilot_import_public_events(p_source_url text,p_events jsonb)
returns jsonb language sql as $$ select jsonb_build_object('accepted_source',p_source_url) $$;
\ir ../../supabase/migrations/20270102000100_recommendation_source_and_material_review.sql

-- Reproduce the production trigger and its firing order, absent in the
-- earlier synthetic schema. No historical publication data is needed.
alter table public.recommended_events add column was_approved boolean not null default false;
alter table public.recommended_attractions add column was_approved boolean not null default false;
create function public.life_pilot_preserve_publication_history()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.was_approved := coalesce(new.was_approved,false) or coalesce(new.is_approved,false);
  else
    new.was_approved := coalesce(new.was_approved,false) or coalesce(old.was_approved,false)
      or coalesce(old.is_approved,false) or coalesce(new.is_approved,false);
  end if;
  return new;
end;
$$;
create trigger preserve_publication_history before insert or update on public.recommended_events
  for each row execute function public.life_pilot_preserve_publication_history();
create trigger preserve_publication_history before insert or update on public.recommended_attractions
  for each row execute function public.life_pilot_preserve_publication_history();

insert into public.recommended_events(id,account,source,name,description,master_url,master_graph_url,is_approved)
values ('publication-history-fixture','owner@example.test','https://example.test/import','Synthetic activity',
        'Synthetic description','https://example.test/event','https://example.test/event.jpg',false);
insert into public.recommended_attractions(id,account,source,name,description,master_url,master_graph_url,is_approved)
values ('publication-history-fixture','owner@example.test','https://example.test/import','Synthetic attraction',
        'Synthetic description','https://example.test/place','https://example.test/place.jpg',false);

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false), set_config('test.admin','yes',false);
set role authenticated;
do $$
declare kind text; version text;
begin
  foreach kind in array array['event','place'] loop
    perform public.admin_set_recommendation_reuse_permission(kind,'publication-history-fixture','Synthetic permission','Synthetic credit');
    version := public.admin_recommendation_material_detail(kind,'publication-history-fixture')->>'review_version';
    begin
      perform public.admin_publish_material_review(kind,'publication-history-fixture',version,array['body','cover','sub_events']);
      raise exception 'Did not reproduce the production publication failure for %', kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_material_review_required' then raise; end if;
    end;
  end loop;
end $$;
reset role;

\ir ../../supabase/migrations/20270103000100_ignore_publication_history_in_review_version.sql

do $$ begin
  if life_pilot_moderation.report_review_version('{"was_approved":false,"description":"same"}')
     is distinct from life_pilot_moderation.report_review_version('{"was_approved":true,"description":"same"}') then
    raise exception 'Publication history still changes the review version';
  end if;
  if life_pilot_moderation.report_review_version('{"was_approved":true,"description":"before"}')
     is not distinct from life_pilot_moderation.report_review_version('{"was_approved":true,"description":"after"}') then
    raise exception 'Editing content stopped changing the review version';
  end if;
end $$;

set role authenticated;
do $$
declare item record; detail jsonb; reviewed text; fresh text; missing text; saved record; id constant text := 'publication-history-fixture';
  checks constant text[] := array['body','cover','sub_events'];
begin
  for item in select * from (values ('event','recommended_events','https://example.test/event'),
                                   ('place','recommended_attractions','https://example.test/place')) as cases(kind,relation,original_url) loop
    detail := public.admin_recommendation_material_detail(item.kind,id);
    reviewed := detail->>'review_version';
    if reviewed is null or detail->>'cover' is not null or detail->>'has_remote_cover' is distinct from 'true'
       or detail->>'url' is distinct from item.original_url then
      raise exception 'Remote cover is not link-only for %', item.kind;
    end if;

    execute format('update public.%I set description=$1 where id=$2',item.relation) using 'Revised synthetic description',id;
    fresh := public.admin_recommendation_material_detail(item.kind,id)->>'review_version';
    begin
      perform public.admin_publish_material_review(item.kind,id,reviewed,checks);
      raise exception 'A stale checklist published %', item.kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_review_version_changed' then raise; end if;
    end;
    begin
      perform public.admin_publish_material_review(item.kind,id,fresh,checks);
      raise exception 'Complete checklist skipped expired reuse evidence for %', item.kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
    end;
    perform public.admin_set_recommendation_reuse_permission(item.kind,id,'Renewed synthetic permission','Synthetic credit');
    foreach missing in array checks loop
      begin
        perform public.admin_publish_material_review(item.kind,id,fresh,array_remove(checks,missing));
        raise exception 'Published % without checking %',item.kind,missing;
      exception when invalid_parameter_value then
        if sqlerrm <> 'recommendation_material_review_required' then raise; end if;
      end;
    end loop;
    execute format('select is_approved,was_approved from public.%I where id=$1',item.relation) into strict saved using id;
    if saved.is_approved or saved.was_approved then raise exception 'Rejected attempts modified % history',item.kind; end if;
    perform public.admin_publish_material_review(item.kind,id,fresh,checks);
    execute format('select is_approved,was_approved,launch_reviewed_cover,master_url from public.%I where id=$1',item.relation)
      into strict saved using id;
    if saved.is_approved is distinct from true or saved.was_approved is distinct from true
       or saved.launch_reviewed_cover is distinct from false or saved.master_url is distinct from item.original_url then
      raise exception 'Published % did not retain history and a link-only cover', item.kind;
    end if;
    if (public.admin_recommendation_material_detail(item.kind,id)->>'review_version') is distinct from fresh then
      raise exception 'Publishing % changed the reviewed content version', item.kind;
    end if;
  end loop;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000004',false),
       set_config('test.email','other-reader@example.test',false),set_config('test.admin','no',false);
do $$ begin
  if not exists(select from public.recommended_events where id='publication-history-fixture' and is_approved and not launch_reviewed_cover and master_url='https://example.test/event')
     or not exists(select from public.recommended_attractions where id='publication-history-fixture' and is_approved and not launch_reviewed_cover and master_url='https://example.test/place') then
    raise exception 'Reader did not see both approved, link-only recommendations';
  end if;
  perform public.submit_recommendation_moderation('event','publication-history-fixture','copyright');
  perform public.submit_recommendation_moderation('place','publication-history-fixture','copyright');
end $$;
reset role;

do $$ begin
  if not exists(select from public.recommended_events where id='publication-history-fixture' and not is_approved and was_approved)
     or not exists(select from public.recommended_attractions where id='publication-history-fixture' and not is_approved and was_approved) then
    raise exception 'Takedown did not preserve publication history';
  end if;
  if exists(select from life_pilot_moderation.approved_import_sources) then
    raise exception 'This test must leave the approval registry empty';
  end if;
end $$;
