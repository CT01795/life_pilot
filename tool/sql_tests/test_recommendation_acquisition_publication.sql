\set ON_ERROR_STOP on
-- Run only in an empty disposable database. This loads the current review/RLS
-- migrations and the test double for the pre-existing deduplicating writer.
\ir test_recommendation_material_revision_gate.sql
\ir ../../supabase/migrations/20270107000100_author_unpublish_recommendation.sql
\ir ../../supabase/migrations/20270108000100_separate_recommendation_acquisition_and_publication.sql

begin;
-- Make the legacy writer double persist what was passed through the real
-- server staging gate, so the actual visibility and publication rules run.
create or replace function life_pilot_launch_private.life_pilot_import_public_events(
  p_source_url text, p_events jsonb
) returns jsonb language plpgsql as $$
begin
  insert into public.recommended_events (
    id, account, source, name, start_date, master_url, description,
    master_graph_url, sub_events, is_approved
  )
  select item.id, 'owner@example.test', p_source_url, item.name, item.start_date,
    item.master_url, item.description, item.master_graph_url, item.sub_events,
    item.is_approved
  from jsonb_populate_recordset(null::public.recommended_events, p_events) item;
  return jsonb_build_object('inserted_rows', jsonb_array_length(p_events));
end $$;

insert into life_pilot_moderation.approved_import_sources
  (endpoint, acquisition_evidence, enabled, expires_at, allowed_queries)
values
  ('https://example.test/catalog','Synthetic temporary staging permission',true,null,array['category=6']),
  ('https://example.test/disabled','Synthetic disabled permission',false,null,null),
  ('https://example.test/expired','Synthetic expired permission',true,now()-interval '1 day',null);

do $$
declare
  endpoint constant text := 'https://example.test/catalog?category=6';
  rejected text;
  version text;
  item_id constant text := 'staging-rights-only';
  checks constant text[] := array['body','cover','sub_events'];
  payload constant jsonb := '[{
    "id":"staging-rights-only","name":"Synthetic event","start_date":"2030-02-01",
    "master_url":"https://example.test/original","description":"Do not store",
    "master_graph_url":"https://example.test/photo.png", "is_approved":true,
    "sub_events":[{"id":"synthetic-child","name":"Child","start_date":"2030-02-01",
      "master_url":"https://example.test/child","description":"Do not store",
      "master_graph_url":"https://example.test/child.png","is_approved":true}]
  }]'::jsonb;
begin
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  set local role authenticated;
  if public.get_approved_missing_public_event_sources(
    array[endpoint,'https://example.test/catalog?category=1'],current_date)
    is distinct from array[endpoint] then
    raise exception 'Discovery did not restrict the shared path to the approved dataset';
  end if;

  foreach rejected in array array[
    'https://example.test/catalog?category=1','https://example.test/catalog',
    'https://example.test/catalog?category=6&extra=1','https://example.test/disabled',
    'https://example.test/expired','https://example.test/other'
  ] loop
    if public.is_recommendation_import_source_approved(rejected) then
      raise exception 'The fetch gate accepted an unapproved source: %', rejected;
    end if;
    begin
      perform public.life_pilot_import_public_events(rejected,payload);
      raise exception 'The write gate accepted an unapproved source: %', rejected;
    exception when insufficient_privilege then
      if sqlerrm <> 'recommendation_import_source_not_approved' then raise; end if;
    end;
  end loop;

  if not public.is_recommendation_import_source_approved(endpoint)
     or public.life_pilot_import_public_events(endpoint,payload)->>'inserted_rows' is distinct from '1' then
    raise exception 'Acquisition permission alone did not allow staging';
  end if;
  if not exists(select from public.recommended_events e where e.id=item_id
    and e.source=endpoint and not e.is_approved and e.description=''
    and e.master_url='https://example.test/original' and e.master_graph_url is null
    and e.sub_events @> '[{"id":"synthetic-child","description":"","master_graph_url":null,
      "is_approved":false,"master_url":"https://example.test/child"}]') then
    raise exception 'The draft leaked material or lost the original link';
  end if;

  version := public.admin_recommendation_material_detail('event',item_id)->>'review_version';
  begin
    perform public.admin_publish_material_review('event',item_id,version,checks);
    raise exception 'Acquisition permission and completed checklist bypassed item reuse approval';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
  perform public.admin_set_recommendation_reuse_permission(
    'event',item_id,'Synthetic per-item reuse permission','Synthetic credit');

  perform set_config('test.uid','10000000-0000-0000-0000-000000000003',true),
    set_config('test.email','reader@example.test',true), set_config('test.admin','no',true);
  if exists(select from public.recommended_events e where e.id=item_id) then
    raise exception 'A reader saw the draft before explicit publication';
  end if;
  begin
    perform public.life_pilot_import_public_events(endpoint,payload);
    raise exception 'A non-admin imported from an approved source';
  exception when insufficient_privilege then
    if sqlerrm <> 'administrator_required' then raise; end if;
  end;

  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  perform public.admin_publish_material_review('event',item_id,version,checks);
  perform set_config('test.uid','10000000-0000-0000-0000-000000000003',true),
    set_config('test.email','reader@example.test',true), set_config('test.admin','no',true);
  if not exists(select from public.recommended_events e where e.id=item_id
    and e.is_approved and e.master_url='https://example.test/original'
    and e.master_graph_url is null) then
    raise exception 'Publication did not show the reviewed facts and original link only';
  end if;
  reset role;
end $$;
rollback;

do $$ begin
  if exists(select from public.recommended_events where id='staging-rights-only')
     or exists(select from life_pilot_moderation.approved_import_sources) then
    raise exception 'Synthetic import rows or source approvals survived rollback';
  end if;
end $$;

-- Reproduce the legacy writer's host restriction for the new feed allowlist.
-- Keep this separate from the publication assertions above.
create or replace function life_pilot_launch_private.life_pilot_import_public_events(
  p_source_url text, p_events jsonb
) returns jsonb language plpgsql as $$
declare v_source text := trim(p_source_url);
begin
  if v_source is null or v_source !~* '^https://www[.]taiwan[.]net[.]tw/'
      or v_source ~ '[[:cntrl:]\\]' then
    raise exception 'Event source is not allowed' using errcode = '42501';
  end if;
  return p_events;
end $$;
\ir ../../supabase/migrations/20270109000100_allow_tourism_open_event_dataset.sql

begin;
do $$
declare
  feed constant text := 'https://media.taiwan.net.tw/XMLReleaseAll_public/v2.0/Zh_tw/Event-json.zip';
  facts constant jsonb := '[{"id":"synthetic-7778","name":"Synthetic tour","start_date":"2030-02-01",
    "master_url":"https://example.test/original","master_graph_url":"https://example.test/image.jpg","is_approved":true}]';
begin
  if exists(select from life_pilot_moderation.approved_import_sources) then
    raise exception 'The tourism migration enabled an endpoint';
  end if;
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  set local role authenticated;
  begin
    perform public.life_pilot_import_public_events(feed,facts);
    raise exception 'The tourism feed bypassed acquisition approval';
  exception when insufficient_privilege then
    if sqlerrm <> 'recommendation_import_source_not_approved' then raise; end if;
  end;
  reset role;
  insert into life_pilot_moderation.approved_import_sources(endpoint,acquisition_evidence,enabled)
  values (feed,'Synthetic 7778 permission',true);
  set local role authenticated;
  if not public.life_pilot_import_public_events(feed,facts) @>
    '[{"is_approved":false,"master_url":"https://example.test/original","master_graph_url":null}]'
  then raise exception 'The 7778 writer did not receive a private facts-only draft'; end if;
  begin
    perform public.life_pilot_import_public_events(feed || '?other=1',facts);
    raise exception 'The private writer extension accepted a different URL';
  exception when insufficient_privilege then
    if sqlerrm <> 'Event source is not allowed' then raise; end if;
  end;
  reset role;
end $$;
rollback;
