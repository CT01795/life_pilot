\set ON_ERROR_STOP on
-- Run only in an empty, disposable PostgreSQL database.
\ir test_recommendation_versioned_review.sql

-- Stand-ins for import internals already exercised by the import suite. This
-- fixture tests whether the new rights gate ever reaches those internals.
create schema life_pilot_launch_private;
create function auth.role() returns text language sql stable as $$ select 'authenticated'::text $$;
create function life_pilot_launch_private.get_missing_public_event_sources(p_urls text[], p_start_date date)
returns text[] language sql stable as $$ select p_urls $$;
create function life_pilot_launch_private.life_pilot_import_public_events(p_source_url text,p_events jsonb)
returns jsonb language sql as $$ select jsonb_build_object('accepted_source',p_source_url) $$;
\ir ../../supabase/migrations/20270102000100_recommendation_source_and_material_review.sql

-- The preceding pagination test left 110 older synthetic pending reports.
-- Close those fixtures so the legacy 100-row list can find this test's report.
update life_pilot_moderation.reports set reviewed_at=created_at
where item_id like 'page-fixture-%';

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false), set_config('test.admin','yes',false);
set role authenticated;
do $$ begin
  if public.get_approved_missing_public_event_sources(array['https://example.test/events'],current_date) <> '{}' then
    raise exception 'An empty source registry allowed an import fetch';
  end if;
  begin
    perform public.life_pilot_import_public_events('https://example.test/events','[]');
    raise exception 'Old import route accepted an unapproved source';
  exception when insufficient_privilege then
    if sqlerrm <> 'recommendation_import_source_not_approved' then raise; end if;
  end;
end $$;
reset role;
insert into life_pilot_moderation.approved_import_sources(endpoint,acquisition_evidence,reuse_evidence,enabled,expires_at)
values ('https://example.test/events','Synthetic acquisition permission','Synthetic facts permission',true,null),
 ('https://example.test/disabled','Synthetic evidence','Synthetic evidence',false,null),
 ('https://example.test/expired','Synthetic evidence','Synthetic evidence',true,now()-interval '1 day');
set role authenticated;
do $$
declare approved constant text := 'https://example.test/events?page=2';
begin
  if public.get_approved_missing_public_event_sources(array[approved,'https://example.test/events-private',
    'https://example.test/disabled','https://example.test/expired','https://example.test.evil.test/events'],current_date)
    is distinct from array[approved] then raise exception 'Endpoint approval extended to other URLs'; end if;
  if public.get_missing_public_event_sources(array['https://example.test/disabled',approved],current_date)
    is distinct from array[approved] then raise exception 'Legacy discovery did not filter sources'; end if;
  if not public.is_recommendation_import_source_approved(approved)
     or public.is_recommendation_import_source_approved('https://example.test/events#unapproved') then
    raise exception 'Proxy permission did not enforce exact endpoints';
  end if;
  if public.life_pilot_import_public_events(approved,'[]')->>'accepted_source' is distinct from approved then
    raise exception 'Approved import did not reach its existing implementation';
  end if;
end $$;
reset role;

insert into public.recommended_events(id,account,source,name,description,master_graph_url,is_approved)
values ('materials-original','owner@example.test',null,'Original event','Own text','aGVsbG8gaW1hZ2U=',false);
insert into public.recommended_attractions(id,account,source,name,description,master_graph_url,is_approved)
values ('materials-import','owner@example.test','https://example.test/events','Imported place','Original description','https://example.test/cover.jpg',false);

set role authenticated;
do $$
declare reviewed text; refreshed text; report_id uuid;
  checks constant text[] := array['body','cover','sub_events'];
begin
  reviewed := public.admin_recommendation_material_detail('event','materials-original')->>'review_version';
  begin
    perform public.admin_publish_material_review('event','materials-original',reviewed,array['body','cover']);
    raise exception 'Partial material confirmation published an event';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_material_review_required' then raise; end if;
  end;
  begin
    update public.recommended_events set is_approved=true where id='materials-original';
    raise exception 'Direct approval bypassed the checklist';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_material_review_required' then raise; end if;
  end;
  update public.recommended_events set description='Edited original text' where id='materials-original';
  begin
    perform public.admin_publish_material_review('event','materials-original',reviewed,checks);
    raise exception 'A stale checklist published an event';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_review_version_changed' then raise; end if;
  end;
  refreshed := public.admin_recommendation_material_detail('event','materials-original')->>'review_version';
  perform public.admin_publish_material_review('event','materials-original',refreshed,checks);
  if not exists(select from public.recommended_events where id='materials-original' and is_approved and launch_reviewed_cover) then
    raise exception 'Original upload was not eligible after explicit review';
  end if;

  reviewed := public.admin_recommendation_material_detail('place','materials-import')->>'review_version';
  if (public.admin_recommendation_material_detail('place','materials-import')->>'cover') is not null then
    raise exception 'Review detail exposed a remote cover for embedding';
  end if;
  begin
    perform public.admin_publish_material_review('place','materials-import',reviewed,checks);
    raise exception 'Checklist skipped required reuse permission';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
  perform public.admin_set_recommendation_reuse_permission('place','materials-import','Synthetic permission','Synthetic credit');
  perform public.admin_publish_material_review('place','materials-import',reviewed,checks);
  if not exists(select from public.recommended_attractions where id='materials-import' and is_approved and not launch_reviewed_cover) then
    raise exception 'The remote cover was enabled for embedding';
  end if;
  perform set_config('test.uid','10000000-0000-0000-0000-000000000004',true),
    set_config('test.email','other-reader@example.test',true),set_config('test.admin','no',true);
  perform public.submit_recommendation_moderation('place','materials-import','copyright');
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true),set_config('test.admin','yes',true);
  select q.id into strict report_id from public.admin_list_recommendation_reports() q where q.item_id='materials-import';
  reviewed := public.admin_recommendation_report_detail(report_id)->>'review_version';
  begin
    perform public.admin_republish_material_review(report_id,reviewed,array['cover','body']);
    raise exception 'An incomplete report review published a place';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_material_review_required' then raise; end if;
  end;
  if not exists(select from public.admin_list_recommendation_reports() q where q.id=report_id) then
    raise exception 'A rejected review closed the report';
  end if;
  perform public.admin_republish_material_review(report_id,reviewed,checks);
  if exists(select from public.admin_list_recommendation_reports() q where q.id=report_id) then
    raise exception 'Complete report review did not close the report';
  end if;
  if has_function_privilege('authenticated','public.admin_republish_reviewed_recommendation(uuid,text)','EXECUTE') then
    raise exception 'Old republishing entry point can skip the checklist';
  end if;
end $$;
reset role;
