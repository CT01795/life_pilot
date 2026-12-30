\set ON_ERROR_STOP on
-- Use an empty disposable database. No production data or external source.
\ir test_recommendation_material_revision_gate.sql
\ir ../../supabase/migrations/20261231000100_allow_authors_to_save_unpublished_recommendations.sql
\ir ../../supabase/migrations/20270107000100_author_unpublish_recommendation.sql

-- The baseline fixture models readers and admins only. Add the production
-- owner visibility assumption, then exercise the operation against RLS.
create policy own_draft on public.recommended_events for select to authenticated
  using (lower(btrim(account)) = (select auth.jwt()->>'email'));
create policy own_draft on public.recommended_attractions for select to authenticated
  using (lower(btrim(account)) = (select auth.jwt()->>'email'));

begin;
do $$
declare
  target record;
  before_row jsonb;
  after_row jsonb;
  version text;
  n integer;
  report_count bigint;
  item constant text := 'author-unpublish-fixture';
  owner constant text := 'owner@example.test';
  admin_id constant text := '10000000-0000-0000-0000-000000000001';
  owner_id constant text := '10000000-0000-0000-0000-000000000002';
  reader_id constant text := '10000000-0000-0000-0000-000000000003';
  checks constant text[] := array['body','cover','sub_events'];
begin
  for target in select * from (values
      ('event', 'recommended_events', 'get_filtered_recommended_events'),
      ('place', 'recommended_attractions', 'get_filtered_recommended_attractions')
    ) as t(kind, relation, reader)
  loop
    execute format('insert into public.%I(id,account,name,description,is_approved)
      values ($1,$2,''Synthetic title'',''Synthetic body'',false)', target.relation)
      using item, owner;
    perform set_config('test.uid',admin_id,true), set_config('test.email','admin@example.test',true),
      set_config('test.admin','yes',true);
    set local role authenticated;
    version := public.admin_recommendation_material_detail(target.kind,item)->>'review_version';
    perform public.admin_publish_material_review(target.kind,item,version,checks);
    begin
      perform public.unpublish_my_recommendation(target.kind,item,'admin@example.test');
      raise exception 'Owner RPC accepted a different administrator';
    exception when insufficient_privilege then null;
    end;
    reset role;
    execute format('select to_jsonb(e) from public.%I e where id=$1',target.relation)
      into strict before_row using item;
    select count(*) into report_count from life_pilot_moderation.reports
      where kind=target.kind and item_id=item;

    perform set_config('test.uid',reader_id,true),set_config('test.email','reader@example.test',true),
      set_config('test.admin','no',true);
    set local role authenticated;
    begin
      perform public.unpublish_my_recommendation(target.kind,item,'reader@example.test');
      raise exception 'Owner RPC accepted another account';
    exception when insufficient_privilege then null;
    end;
    execute format('select count(*) from public.%I($1) where is_approved',target.reader)
      into n using json_build_object('id',item);
    if n <> 1 then raise exception 'Rejected action changed public visibility'; end if;
    reset role;
    set local role anon;
    begin
      perform public.unpublish_my_recommendation(target.kind,item,owner);
      raise exception 'Anonymous actor could unpublish';
    exception when insufficient_privilege then null;
    end;
    reset role;
    perform set_config('test.uid',owner_id,true),set_config('test.email',owner,true);
    set local role authenticated;
    begin
      perform public.unpublish_my_recommendation(target.kind,item,'reader@example.test');
      raise exception 'Obsolete account scope reached the write';
    exception when insufficient_privilege then null;
    end;
    perform public.unpublish_my_recommendation(target.kind,item,owner);
    perform public.unpublish_my_recommendation(target.kind,item,owner);
    execute format('select to_jsonb(e) from public.%I e where id=$1',target.relation)
      into strict after_row using item;
    if after_row->>'is_approved' is distinct from 'false'
       or after_row->>'was_approved' is distinct from 'true'
       or after_row - array['is_approved','launch_reviewed_cover']
          is distinct from before_row - array['is_approved','launch_reviewed_cover'] then
      raise exception 'Unpublish changed submission content or lost history: %',target.kind;
    end if;
    begin
      execute format('update public.%I set is_approved=true where id=$1',target.relation) using item;
      get diagnostics n = row_count;
      if n <> 0 then raise exception 'Owner could republish directly'; end if;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_material_review_required' then raise; end if;
    end;
    perform set_config('test.uid',reader_id,true),set_config('test.email','reader@example.test',true);
    execute format('select count(*) from public.%I($1)',target.reader)
      into n using json_build_object('id',item);
    if n <> 0 then raise exception 'Public reader still saw %',target.kind; end if;
    reset role;
    if (select count(*) from life_pilot_moderation.reports
          where kind=target.kind and item_id=item) <> report_count then
      raise exception 'Author unpublish created or resolved a report';
    end if;
    if exists(select from life_pilot_moderation.material_reviews
          where kind=target.kind and item_id=item) then
      raise exception 'Old material checklist still allows republication';
    end if;

    perform set_config('test.uid',admin_id,true),set_config('test.email','admin@example.test',true),
      set_config('test.admin','yes',true);
    set local role authenticated;
    version := public.admin_recommendation_material_detail(target.kind,item)->>'review_version';
    perform public.admin_publish_material_review(target.kind,item,version,checks);
    reset role;
  end loop;
end $$;
rollback;
