\set ON_ERROR_STOP on
-- Run in an empty disposable database only. No source is fetched, and no email is sent.
\ir test_recommendation_review_source_credit.sql
\ir ../../supabase/migrations/20270108000100_separate_recommendation_acquisition_and_publication.sql
\ir ../../supabase/migrations/20270110000100_provisional_recommendation_import_sources.sql
\ir ../../supabase/migrations/20270112000100_recommendation_review_acquisition_status.sql

begin;
insert into life_pilot_moderation.approved_import_sources
  (endpoint, acquisition_evidence, enabled, allowed_queries)
values ('https://example.test/official', 'Synthetic licence evidence', true, array['category=6']);

insert into public.recommended_events
  (id, account, source, master_url, name, description, is_approved)
values
  ('acquisition-verified','owner@example.test','https://example.test/official?category=6',
   'https://example.test/event','Synthetic official event','',false),
  ('acquisition-out-of-scope','owner@example.test','https://example.test/official?category=19',
   null,'Synthetic out of scope','',false),
  ('acquisition-provisional','owner@example.test','https://strolltimes.com/events-data.csv',
   null,'Synthetic provisional event','',false),
  ('acquisition-original','owner@example.test',null,
   null,'Synthetic original','Original notice drill entry',false);

do $$
declare
  checks constant text[] := array['body','cover','sub_events'];
  detail jsonb;
  report_id uuid;
begin
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  set local role authenticated;
  if not public.admin_recommendation_material_detail('event','acquisition-verified')
      @> '{"acquisition_status":"verified","reuse_credit":null}'::jsonb
    or not public.admin_recommendation_material_detail('event','acquisition-out-of-scope')
      @> '{"acquisition_status":"not_allowed","reuse_credit":null}'::jsonb
    or not public.admin_recommendation_material_detail('event','acquisition-provisional')
      @> '{"acquisition_status":"provisional_unverified","reuse_credit":null}'::jsonb
    or not public.admin_recommendation_material_detail('event','acquisition-original')
      @> '{"acquisition_status":null,"reuse_credit":null}'::jsonb then
    raise exception 'The preview does not match the real acquisition gate';
  end if;
  perform public.admin_set_recommendation_reuse_permission(
    'event','acquisition-provisional','Confidential evidence for synthetic notice','Synthetic public credit');
  detail := public.admin_recommendation_material_detail('event','acquisition-provisional');
  if not detail @> '{"acquisition_status":"provisional_unverified","reuse_credit":"Synthetic public credit"}'::jsonb
    or detail::text like '%Confidential evidence%' then
    raise exception 'Credit changed acquisition status or exposed private evidence';
  end if;
  begin
    detail := public.admin_recommendation_material_detail('event','acquisition-verified');
    perform public.admin_publish_material_review(
      'event','acquisition-verified',detail->>'review_version',checks);
    raise exception 'Verified acquisition bypassed item reuse permission';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;

  -- Synthetic moderation exercise: an independently authorized publication
  -- is taken down and kept unpublished, without involving a real mail case.
  detail := public.admin_recommendation_material_detail('event','acquisition-provisional');
  perform public.admin_publish_material_review(
    'event','acquisition-provisional',detail->>'review_version',checks);
  perform set_config('test.uid','10000000-0000-0000-0000-000000000003',true),
    set_config('test.email','reader@example.test',true), set_config('test.admin','no',true);
  perform public.submit_recommendation_moderation('event','acquisition-provisional','copyright');
  reset role;
  select id into strict report_id from life_pilot_moderation.reports
    where item_id='acquisition-provisional' and reviewed_at is null;
  if (select is_approved from public.recommended_events where id='acquisition-provisional') is not false then
    raise exception 'The reported item was not taken down';
  end if;
  set local role authenticated;
  begin
    perform public.admin_recommendation_report_detail(report_id);
    raise exception 'The reporting account could access the admin review details';
  exception when insufficient_privilege then
    if sqlerrm <> 'administrator_required' then raise; end if;
  end;
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  detail := public.admin_recommendation_report_detail(report_id);
  if not detail @> '{"acquisition_status":"provisional_unverified","reuse_credit":"Synthetic public credit"}'::jsonb
    or detail::text like '%Confidential evidence%' then
    raise exception 'The report preview exposed evidence or lost source status';
  end if;
  perform public.admin_resolve_recommendation_report(report_id,true);
  reset role;
  if (select is_approved from public.recommended_events where id='acquisition-provisional') is not false
    or not exists(select from life_pilot_moderation.reports where id=report_id and reviewed_at is not null) then
    raise exception 'Closing without a publish action restored the publication';
  end if;
end $$;
rollback;
