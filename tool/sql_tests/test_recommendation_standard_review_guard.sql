\set ON_ERROR_STOP on
-- Run only on a disposable local database.
\ir test_recommendation_author_unpublish.sql
\ir ../../supabase/migrations/20270113000100_guard_recommendation_standard_review.sql

begin;
do $$
declare
  target record;
  edits text;
  row_data jsonb;
  item constant text := 'standard-review-fixture';
  checks constant text[] := array['body','cover','sub_events'];
  review_version text;
begin
  for target in select * from (values ('event','recommended_events'), ('place','recommended_attractions')) t(kind,relation)
  loop
    reset role;
    perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
      set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
    execute format('insert into public.%I (id,account,source,name,master_url,description,master_graph_url,sub_events,is_approved)
      values ($1,''owner@example.test'',''https://example.test/feed'',''Synthetic item'',
      ''https://example.test/original'',''Third-party text'',''aGVsbG8gaW1hZ2U='',
      ''[{"name":"Child","sub_events":[{"description":"Third-party nested text"}]}]'',false)', target.relation)
      using item;
    set local role authenticated;
    foreach edits in array array[
      '',
      ', master_graph_url=null, sub_events=null',
      ', description=null, sub_events=null',
      ', description=null, master_graph_url=null',
      ', description=null, sub_events=null, master_graph_url=''https://example.test/remote-cover''',
      ', description=null, master_graph_url=null, sub_events=null, is_approved=true'
    ] loop
      begin
        execute format('update public.%I set source=null, launch_preexisting_recommendation=false%s where id=$1',
          target.relation, edits) using item;
        raise exception 'Unsafe conversion succeeded for %: %', target.kind, edits;
      exception when invalid_parameter_value then
        if sqlerrm <> 'recommendation_standard_review_requires_clean_draft' then raise; end if;
      end;
    end loop;
    execute format('select to_jsonb(r) from public.%I r where id=$1',target.relation)
      into strict row_data using item;
    if not row_data @> '{"source":"https://example.test/feed","description":"Third-party text","is_approved":false}' then
      raise exception 'Rejected conversion changed the existing draft';
    end if;
    review_version := public.admin_recommendation_material_detail(target.kind,item)->>'review_version';
    begin
      perform public.admin_publish_material_review(target.kind,item,review_version,checks);
      raise exception 'Existing reuse check no longer protects %', target.kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
    end;

    execute format('update public.%I set source=null, launch_preexisting_recommendation=false,
      description='''', master_graph_url=null, sub_events=''[]'', is_approved=false where id=$1',target.relation)
      using item;
    execute format('select to_jsonb(r) from public.%I r where id=$1',target.relation)
      into strict row_data using item;
    if not row_data @> '{"source":null,"is_approved":false,"master_url":"https://example.test/original"}' then
      raise exception 'Clean conversion did not preserve the link and pending state';
    end if;
    execute format('update public.%I set description=''Third-party text restored'' where id=$1',target.relation)
      using item;
    execute format('select to_jsonb(r) from public.%I r where id=$1',target.relation)
      into strict row_data using item;
    if not row_data @> '{"source":"https://example.test/feed","is_approved":false}' then
      raise exception 'Restoring materials in a later edit bypassed provenance';
    end if;
    review_version := public.admin_recommendation_material_detail(target.kind,item)->>'review_version';
    begin
      perform public.admin_publish_material_review(target.kind,item,review_version,checks);
      raise exception 'A two-step edit bypassed reuse approval';
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
    end;
    execute format('update public.%I set source=null, description='''' where id=$1',target.relation)
      using item;
    review_version := public.admin_recommendation_material_detail(target.kind,item)->>'review_version';
    perform public.admin_publish_material_review(target.kind,item,review_version,checks);
    perform set_config('test.uid','10000000-0000-0000-0000-000000000003',true),
      set_config('test.email','reader@example.test',true), set_config('test.admin','no',true);
    execute format('select to_jsonb(r) from public.%I r where id=$1',target.relation)
      into strict row_data using item;
    if not row_data @> '{"is_approved":true,"description":"","master_graph_url":null,"sub_events":[]}' then
      raise exception 'An explicit review did not publish the clean facts-only item';
    end if;
  end loop;
  reset role;
end $$;
rollback;
