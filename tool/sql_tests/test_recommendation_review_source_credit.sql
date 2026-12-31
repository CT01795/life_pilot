\set ON_ERROR_STOP on
-- Run only in an empty disposable database.
\ir test_recommendation_material_revision_gate.sql
\ir ../../supabase/migrations/20270111000100_recommendation_review_source_credit.sql

begin;
insert into public.recommended_events
  (id, account, source, master_url, name, description, is_approved)
values
  ('source-review-event', 'owner@example.test', 'https://example.test/official-feed',
   'https://example.test/page', 'Synthetic sourced event', '', false),
  ('source-review-original', 'owner@example.test', null, 'https://example.test/link',
   'Synthetic original', 'Original text', false);
insert into public.recommended_attractions
  (id, account, source, name, description, is_approved)
values ('source-review-place', 'owner@example.test', 'https://example.test/place-feed',
  'Synthetic place', '', false);

do $$
declare
  material jsonb;
  original jsonb;
  report jsonb;
  report_id uuid;
  version text;
  checks constant text[] := array['body','cover','sub_events'];
begin
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  set local role authenticated;
  material := public.admin_recommendation_material_detail('event','source-review-event');
  original := public.admin_recommendation_material_detail('event','source-review-original');
  version := material->>'review_version';
  if not material @> '{"import_source":"https://example.test/official-feed","reuse_credit":null}'::jsonb
    or not original @> '{"import_source":null,"reuse_credit":null}'::jsonb then
    raise exception 'Source and credit preview do not distinguish imports and originals';
  end if;
  begin
    perform public.admin_publish_material_review('event','source-review-event',version,checks);
    raise exception 'Review preview bypassed single-item reuse authorization';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
  perform public.admin_set_recommendation_reuse_permission(
    'event','source-review-event','Confidential synthetic evidence','Synthetic public credit');
  material := public.admin_recommendation_material_detail('event','source-review-event');
  if material->>'reuse_credit' is distinct from 'Synthetic public credit'
      or material->>'review_version' is distinct from version
      or material::text like '%Confidential synthetic evidence%' then
    raise exception 'Review preview leaked evidence, lost credit, or changed the version';
  end if;
  if exists(select from public.recommended_events where id='source-review-event' and is_approved) then
    raise exception 'Adding credit auto-published the item';
  end if;
  perform public.admin_publish_material_review('event','source-review-event',version,checks);
  perform set_config('test.uid','10000000-0000-0000-0000-000000000003',true),
    set_config('test.email','reader@example.test',true), set_config('test.admin','no',true);
  perform public.submit_recommendation_moderation('event','source-review-event','copyright');
  begin
    perform public.admin_recommendation_material_detail('event','source-review-event');
    raise exception 'Non-admin read the reviewer preview';
  exception when insufficient_privilege then
    if sqlerrm <> 'administrator_required' then raise; end if;
  end;
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  reset role;
  select id into strict report_id from life_pilot_moderation.reports
    where item_id='source-review-event' and reviewed_at is null;
  set local role authenticated;
  report := public.admin_recommendation_report_detail(report_id);
  if not report @> '{"import_source":"https://example.test/official-feed","reuse_credit":"Synthetic public credit"}'::jsonb
      or report::text like '%Confidential synthetic evidence%'
      or (public.admin_recommendation_material_detail('place','source-review-place')->>'import_source')
         is distinct from 'https://example.test/place-feed' then
    raise exception 'Reports or places did not get the same safe source preview';
  end if;
  reset role;
end $$;
rollback;
