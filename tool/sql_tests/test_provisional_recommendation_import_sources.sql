\set ON_ERROR_STOP on
-- Run only in a disposable PostgreSQL database. No providers are contacted.
\ir test_recommendation_acquisition_publication.sql
\ir ../../supabase/migrations/20270110000100_provisional_recommendation_import_sources.sql

begin;
create or replace function life_pilot_launch_private.life_pilot_import_public_events(
  p_source_url text, p_events jsonb
) returns jsonb language sql as $$ select p_events $$;

do $$
declare
  csv constant text := 'https://strolltimes.com/events-data.csv';
  weekend constant text := 'https://strolltimes.com/weekend.json';
  accupass constant text := 'https://www.accupass.com/search?p=free&q=活動&s=latest&t=none';
  paper constant text := 'https://www.paperwindmill.com.tw/zh-tw/paper/schedule';
  ntpc constant text := 'https://www.ntpc.gov.tw/ch/home.jsp';
  taipei constant text := 'https://cultureexpress.taipei/OpenData/Event/C000003';
  approved_urls text[] := array[csv,weekend,accupass,paper||'?page=1',paper||'?page=2',ntpc,taipei];
  blocked_urls text[] := array[csv||'?anything=1','https://strolltimes.com/an-article',
    accupass||'&other=1',paper,paper||'?page=3',ntpc||'?id=other',taipei||'/other'];
  drafts jsonb;
begin
  if (select count(*) from life_pilot_moderation.provisional_import_sources
      where enabled and status = 'acquisition_unverified') <> 6
     or exists(select from life_pilot_moderation.approved_import_sources) then
    raise exception 'The six exceptions must not be recorded as verified sources';
  end if;
  insert into life_pilot_moderation.approved_import_sources(endpoint,acquisition_evidence,enabled,allowed_queries)
  select 'https://cloud.culture.tw/frontsite/trans/SearchShowAction.do',
    'Synthetic verified culture grant', true,
    array_agg('method=doFindTypeJ&category=' || category)
  from unnest(array[1,2,3,4,5,6,7,8,11,13,14,15,17]) category;
  if (select count(*) from unnest(array[1,2,3,4,5,6,7,8,11,13,14,15,17]) category
      where life_pilot_moderation.import_source_allowed(
        'https://cloud.culture.tw/frontsite/trans/SearchShowAction.do?method=doFindTypeJ&category=' || category)) <> 13
    or life_pilot_moderation.import_source_allowed(
      'https://cloud.culture.tw/frontsite/trans/SearchShowAction.do?method=doFindTypeJ&category=19') then
    raise exception 'The provisional registry changed verified culture scope';
  end if;
  perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
    set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
  set local role authenticated;
  if public.get_approved_missing_public_event_sources(approved_urls || blocked_urls,current_date)
      is distinct from approved_urls then
    raise exception 'Unexpected URL authorized by a provisional source';
  end if;
  drafts := public.life_pilot_import_public_events(csv,
    '[{"id":"provisional-fixture","name":"Synthetic event","start_date":"2030-01-01",
      "is_approved":true,"description":"external text","master_graph_url":"https://example.test/cover",
      "master_url":"https://example.test/original"}]');
  if not drafts @> '[{"is_approved":false,"description":"","master_graph_url":null,
      "master_url":"https://example.test/original"}]' then
    raise exception 'Provisional import bypassed pending facts-only staging';
  end if;
  begin
    perform public.life_pilot_import_public_events(csv||'?anything=1','[]');
    raise exception 'The write gate accepted a URL outside the exception';
  exception when insufficient_privilege then
    if sqlerrm <> 'recommendation_import_source_not_approved' then raise; end if;
  end;
  begin
    perform 1 from life_pilot_moderation.provisional_import_sources;
    raise exception 'The source review table is exposed to an App role';
  exception when insufficient_privilege then null;
  end;
  reset role;

  update life_pilot_moderation.provisional_import_sources
    set activated_at = now()-interval '8 days'
    where endpoint=csv;
  if not life_pilot_moderation.import_source_allowed(csv) then
    raise exception 'An enabled exception stopped automatically after seven days';
  end if;
  update life_pilot_moderation.provisional_import_sources set enabled=false
    where endpoint=weekend;
  if life_pilot_moderation.import_source_allowed(weekend) then
    raise exception 'A disabled exception still allows fetching';
  end if;
  insert into life_pilot_moderation.approved_import_sources(endpoint,acquisition_evidence,enabled)
  values (ntpc,'Synthetic registry override',false);
  if life_pilot_moderation.import_source_allowed(ntpc) then
    raise exception 'A provisional exception bypassed the verified registry disable';
  end if;
end $$;
rollback;
