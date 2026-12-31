\set ON_ERROR_STOP on
-- Run only in a disposable PostgreSQL database. No provider is contacted.
\ir test_recommendation_review_acquisition_status.sql

create temporary table prior_provisional_sources as
select * from life_pilot_moderation.provisional_import_sources
where endpoint <> 'https://cultureexpress.taipei/OpenData/Event/C000003';

\ir ../../supabase/migrations/20270114000100_verify_taipei_culture_express_source.sql

begin;
-- Persist the result of the real staging gate without contacting a provider.
create or replace function life_pilot_launch_private.life_pilot_import_public_events(
  p_source_url text, p_events jsonb
) returns jsonb language plpgsql as $$
begin
  insert into public.recommended_events
    (id, account, source, name, start_date, master_url, description,
      master_graph_url, sub_events, is_approved)
  select item.id, 'owner@example.test', p_source_url, item.name, item.start_date,
    item.master_url, item.description, item.master_graph_url, item.sub_events,
    item.is_approved
  from jsonb_populate_recordset(null::public.recommended_events, p_events) item;
  return p_events;
end $$;

do $$
declare
  endpoint_url constant text := 'https://cultureexpress.taipei/OpenData/Event/C000003';
  item_id constant text := 'taipei-151940-fixture';
  detail jsonb;
begin
  if not exists (
    select from life_pilot_moderation.approved_import_sources s
    where s.endpoint=endpoint_url and s.enabled and s.exact_url_only
      and s.reuse_evidence is null
      and s.acquisition_evidence like '%https://data.gov.tw/dataset/151940%'
      and s.acquisition_evidence like '%https://data.gov.tw/license%'
  ) or (select count(*) from life_pilot_moderation.provisional_import_sources) <> 5
     or exists (
       select * from prior_provisional_sources
       except select * from life_pilot_moderation.provisional_import_sources
     ) or exists (
       select from prior_provisional_sources s cross join lateral unnest(s.exact_urls) u(url)
       where not s.enabled or not life_pilot_moderation.import_source_allowed(u.url)
     ) then
    raise exception 'Exactly one source should move; the other five must stay unchanged and usable';
  end if;

  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  set local role authenticated;
  if public.get_approved_missing_public_event_sources(
    array[endpoint_url,endpoint_url||'?',endpoint_url||'?page=2',endpoint_url||'/other'],
    current_date) is distinct from array[endpoint_url] then
    raise exception 'Only the exact catalog URL should be discoverable';
  end if;
  begin
    perform public.life_pilot_import_public_events(endpoint_url||'?page=2','[]');
    raise exception 'A URL outside the verified scope was accepted for import';
  exception when insufficient_privilege then
    if sqlerrm <> 'recommendation_import_source_not_approved' then raise; end if;
  end;

  perform public.life_pilot_import_public_events(endpoint_url,'[{
    "id":"taipei-151940-fixture","name":"Synthetic event","start_date":"2030-02-01",
    "master_url":"https://example.test/original","description":"External text",
    "master_graph_url":"https://example.test/cover.png","is_approved":true,
    "sub_events":[{"name":"Synthetic child","master_url":"https://example.test/child",
      "description":"External child text","master_graph_url":"https://example.test/child.png",
      "is_approved":true}]
  }]');
  if not exists (select from public.recommended_events e where e.id=item_id
    and e.source=endpoint_url and e.is_approved is false and e.description=''
    and e.master_url='https://example.test/original' and e.master_graph_url is null
    and e.sub_events @> '[{"description":"","master_graph_url":null,
      "is_approved":false,"master_url":"https://example.test/child"}]') then
    raise exception 'Verified acquisition changed staging or embedded external material';
  end if;
  detail := public.admin_recommendation_material_detail('event',item_id);
  if not detail @> '{"acquisition_status":"verified","reuse_credit":null}'::jsonb then
    raise exception 'Admin review should show verified acquisition without a public reuse credit';
  end if;
  begin
    perform public.admin_publish_material_review(
      'event',item_id,detail->>'review_version',array['body','cover','sub_events']);
    raise exception 'Acquisition evidence was treated as item publication approval';
  exception when invalid_parameter_value then
    if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
  end;
  perform set_config('test.uid','10000000-0000-0000-0000-000000000003',true),
    set_config('test.email','reader@example.test',true), set_config('test.admin','no',true);
  if exists (select from public.recommended_events e where e.id=item_id) then
    raise exception 'A reader can see a newly staged draft';
  end if;
  reset role;
end $$;
rollback;
