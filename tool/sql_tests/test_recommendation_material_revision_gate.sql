\set ON_ERROR_STOP on
-- Run only in an empty, disposable PostgreSQL database.
\ir test_recommendation_publication_history.sql

alter table public.recommended_events add column page_views integer not null default 0;
alter table public.recommended_attractions add column page_views integer not null default 0;
-- Stand-ins for the older full-row API shape, intentionally without an
-- approval predicate: the legacy call must still inherit table visibility.
create function public.get_filtered_recommended_events(json)
returns setof public.recommended_events language sql stable security invoker as $$
  select * from public.recommended_events where id = $1->>'id'
$$;
create function public.get_filtered_recommended_attractions(json)
returns setof public.recommended_attractions language sql stable security invoker as $$
  select * from public.recommended_attractions where id = $1->>'id'
$$;

begin;
do $$
declare relation text;
begin
  foreach relation in array array['recommended_events','recommended_attractions'] loop
    -- Simulate rows published before the materials checklist existed.
    execute format('alter table public.%I disable trigger release_require_material_review',relation);
    execute format('insert into public.%I
      (id,account,name,description,master_url,master_graph_url,is_approved)
      values (''legacy-unreviewed'',''owner@example.test'',''Legacy'',''Unreviewed body'',
        ''https://example.test/source'',''https://example.test/legacy.jpg'',true)',relation);
    execute format('alter table public.%I enable trigger release_require_material_review',relation);
    execute format('insert into public.%I (id,account,name,description,master_url,master_graph_url,sub_events,is_approved)
      values (''material-revision'',''owner@example.test'',''Synthetic'',''Initial body'',
        ''https://example.test/source'',''aGVsbG8gaW1hZ2U='',
        ''[{"name":"Child","master_graph_url":"https://example.test/child.jpg",
           "master_url":"https://example.test/child"}]'',false),
      (''material-import'',''owner@example.test'',''External'',''Imported body'',
        ''https://example.test/original'',''https://example.test/hero.jpg'',null,false)',relation);
    execute format('update public.%I set source=''https://example.test/feed''
      where id=''material-import''',relation);
  end loop;
end $$;
commit;

\ir ../../supabase/migrations/20270104000100_recommendation_material_revision_gate.sql

begin;
do $$
declare item record; mutation text; version text; before_version text; row_data jsonb; api_data jsonb;
  checks constant text[] := array['body','cover','sub_events'];
  admin_id constant text := '10000000-0000-0000-0000-000000000001';
  reader_id constant text := '10000000-0000-0000-0000-000000000004';
begin
  for item in select * from (values
      ('event','recommended_events','get_filtered_recommended_events'),
      ('place','recommended_attractions','get_filtered_recommended_attractions'))
      as t(kind, relation, rpc)
  loop
    execute format('select to_jsonb(e) from public.%I e where id=''legacy-unreviewed''', item.relation)
      into strict row_data;
    if row_data->>'is_approved' <> 'false' or row_data->>'was_approved' <> 'true'
      or row_data->>'description' <> 'Unreviewed body' or row_data->>'master_graph_url' is not null then
      raise exception 'Legacy material was not safely retired: %', item.kind;
    end if;

    perform set_config('test.uid',admin_id,true),set_config('test.email','admin@example.test',true),set_config('test.admin','yes',true);
    set local role authenticated;
    version := public.admin_recommendation_material_detail(item.kind,'material-revision')->>'review_version';
    perform public.admin_publish_material_review(item.kind,'material-revision',version,checks);
    execute format('update public.%I set page_views=page_views+1,launch_reuse_credit=''Updated credit''
      where id=''material-revision'' returning to_jsonb(%I)',item.relation,item.relation) into strict row_data;
    if row_data->>'is_approved' <> 'true' or row_data->>'launch_reviewed_cover' <> 'true' then
      raise exception 'Metrics/credit changed publication: %',item.kind;
    end if;
    perform set_config('test.admin','no',true),set_config('test.uid',reader_id,true);
    perform set_config('test.email','other-reader@example.test',true);
    execute format('select to_jsonb(e) from public.%I($1) e',item.rpc)
      using '{"id":"material-revision"}'::json into strict api_data;
    if api_data->>'master_graph_url' <> 'aGVsbG8gaW1hZ2U='
       or api_data #>> '{sub_events,0,master_graph_url}' is not null
       or api_data #>> '{sub_events,0,master_url}' is distinct from 'https://example.test/child' then
      raise exception 'Legacy reader returned unsafe child cover or lost a verified cover/link: %',item.kind;
    end if;
    execute format('select to_jsonb(e) from public.%I($1) e',item.rpc)
      using '{"id":"legacy-unreviewed"}'::json into api_data;
    if api_data is not null then raise exception 'Legacy reader saw unreviewed material: %',item.kind; end if;

    foreach mutation in array array[
      'description = ''Revised body''',
      'master_graph_url = ''https://example.test/new.jpg''',
      'sub_events = ''[{"name":"Revised child"}]'''
    ] loop
      perform set_config('test.uid',admin_id,true),set_config('test.email','admin@example.test',true),set_config('test.admin','yes',true);
      before_version := public.admin_recommendation_material_detail(item.kind,'material-revision')->>'review_version';
      execute format('update public.%I set %s where id=''material-revision'' returning to_jsonb(%I)',
        item.relation,mutation,item.relation) into strict row_data;
      if row_data->>'is_approved' <> 'false' or row_data->>'was_approved' <> 'true'
         or row_data->>'launch_reviewed_cover' <> 'false' then
        raise exception 'Material edit did not retire the public version: % / %',item.kind,mutation;
      end if;
      begin
        perform public.admin_publish_material_review(item.kind,'material-revision',before_version,checks);
        raise exception 'Old review published the revised material';
      exception when invalid_parameter_value then
        if sqlerrm <> 'recommendation_review_version_changed' then raise; end if;
      end;
      perform set_config('test.admin','no',true),set_config('test.uid',reader_id,true);
      perform set_config('test.email','other-reader@example.test',true);
      execute format('select to_jsonb(e) from public.%I($1) e',item.rpc)
        using '{"id":"material-revision"}'::json into api_data;
      if api_data is not null then raise exception 'Legacy reader saw a revised draft: %',item.kind; end if;
      perform set_config('test.uid',admin_id,true),set_config('test.email','admin@example.test',true),set_config('test.admin','yes',true);
      version := public.admin_recommendation_material_detail(item.kind,'material-revision')->>'review_version';
      perform public.admin_publish_material_review(item.kind,'material-revision',version,checks);
    end loop;

    version := public.admin_recommendation_material_detail(item.kind,'material-import')->>'review_version';
    begin
      perform public.admin_publish_material_review(item.kind,'material-import',version,checks);
      raise exception 'Cover cleanup bypassed reuse authorization';
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
    end;
    perform public.admin_set_recommendation_reuse_permission(item.kind,'material-import','Synthetic evidence','Synthetic credit');
    perform public.admin_publish_material_review(item.kind,'material-import',version,checks);
    perform set_config('test.admin','no',true),set_config('test.uid',reader_id,true);
    perform set_config('test.email','other-reader@example.test',true);
    execute format('select to_jsonb(e) from public.%I($1) e',item.rpc)
      using '{"id":"material-import"}'::json into strict api_data;
    if api_data->>'master_graph_url' is not null
       or api_data->>'master_url' is distinct from 'https://example.test/original' then
      raise exception 'Legacy reader saw external cover or lost original link: %',item.kind;
    end if;
    execute format('select to_jsonb(e) from public.%I e where id=''material-import''',item.relation)
      into strict row_data;
    if row_data->>'master_graph_url' is not null then
      raise exception 'The old direct read returned an external cover: %',item.kind;
    end if;
    reset role;
    perform set_config('test.uid','',true),set_config('test.email','',true);
    set local role anon;
    execute format('select to_jsonb(e) from public.%I($1) e',item.rpc)
      using '{"id":"legacy-unreviewed"}'::json into api_data;
    if api_data is not null then raise exception 'Anonymous reader saw unreviewed material: %',item.kind; end if;
    reset role;
    perform set_config('test.uid',reader_id,true),set_config('test.email','other-reader@example.test',true);
    set local role authenticated;
    perform public.submit_recommendation_moderation(item.kind,'material-import','copyright');
    execute format('select to_jsonb(e) from public.%I($1) e',item.rpc)
      using '{"id":"material-import"}'::json into api_data;
    if api_data is not null then raise exception 'Legacy reader saw reported material: %',item.kind; end if;
    reset role;
  end loop;
  if exists(select from life_pilot_moderation.approved_import_sources) then
    raise exception 'No import source may be enabled for this test';
  end if;
end $$;
rollback;
