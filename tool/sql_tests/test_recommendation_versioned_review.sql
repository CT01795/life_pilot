\set ON_ERROR_STOP on
-- Run only against an empty, disposable PostgreSQL database.
\ir test_recommendation_launch_review.sql
\ir ../../supabase/migrations/20270101000100_versioned_recommendation_report_review.sql

-- Older dates and equal timestamps force traversal across multiple cursor pages.
insert into life_pilot_moderation.reports(id, actor, kind, item_id, label, reason, created_at)
select ('20000000-0000-0000-0000-' || lpad(i::text, 12, '0'))::uuid,
       '10000000-0000-0000-0000-000000000004',
       case when i % 2 = 0 then 'event' else 'place' end,
       'page-fixture-' || i, 'Synthetic queue item', 'inappropriate',
       '2000-01-01 00:00:00.123456+00'::timestamptz
from generate_series(1,110) i;

set role authenticated;
do $$ begin
  begin
    perform public.admin_list_recommendation_reports_page();
    raise exception 'A non-admin read the report queue';
  exception when insufficient_privilege then
    if sqlerrm <> 'administrator_required' then raise; end if;
  end;
  begin
    perform public.admin_republish_reviewed_recommendation(null,null);
    raise exception 'A non-admin reached versioned publication';
  exception when insufficient_privilege then
    if sqlerrm <> 'administrator_required' then raise; end if;
  end;
end $$;
select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
do $$
declare ids text[]; cursor_id uuid; cursor_at timestamptz;
begin
  select array_agg(item_id order by created_at,id) into ids
  from public.admin_list_recommendation_reports_page();
  if cardinality(ids)<>51 or ids[1]<>'page-fixture-1' or ids[51]<>'page-fixture-51' then
    raise exception 'Wrong first page or lookahead';
  end if;
  select id, created_at into strict cursor_id,cursor_at
  from public.admin_list_recommendation_reports_page() where item_id='page-fixture-50';
  select array_agg(item_id order by created_at,id) into ids
  from public.admin_list_recommendation_reports_page(cursor_at,cursor_id);
  if cardinality(ids)<>51 or ids[1]<>'page-fixture-51' or ids[51]<>'page-fixture-101' then
    raise exception 'Same-timestamp second page skipped or repeated rows';
  end if;
  select id, created_at into strict cursor_id,cursor_at
  from public.admin_list_recommendation_reports_page(cursor_at,cursor_id) where item_id='page-fixture-100';
  select array_agg(item_id order by created_at,id) filter (where item_id like 'page-fixture-%') into ids
  from public.admin_list_recommendation_reports_page(cursor_at,cursor_id);
  if cardinality(ids)<>10 or ids[1]<>'page-fixture-101' or ids[10]<>'page-fixture-110' then
    raise exception 'Reports beyond the old 100-row limit are missing';
  end if;
  if has_function_privilege('authenticated','public.admin_republish_reported_recommendation(uuid)','EXECUTE') then
    raise exception 'The old review-less RPC remains callable';
  end if;
end $$;
reset role;

insert into public.recommended_events(id, account, source, name, description, is_approved)
values ('version-fixture', 'owner@example.test', 'https://example.test/source', 'Review event', 'Original', false);
insert into public.recommended_attractions(id, account, source, name, description, is_approved)
values ('version-fixture', 'owner@example.test', 'https://example.test/source', 'Review place', 'Original', false);
insert into life_pilot_moderation.reports(id, actor, kind, item_id, label, reason, created_at)
values ('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000004',
        'event','version-fixture','Review event','inappropriate','1999-01-01'),
       ('30000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000004',
        'place','version-fixture','Review place','inappropriate','1999-01-01');

set role authenticated;
do $$
declare item record; original text; current_version text;
begin
  for item in select * from public.admin_list_recommendation_reports_page() q where q.item_id='version-fixture' loop
    perform public.admin_set_recommendation_reuse_permission(item.kind,item.item_id,'Original permission','Original credit');
    original := public.admin_recommendation_report_detail(item.id)->>'review_version';
    if original is null then raise exception 'Missing reviewed version for %', item.kind; end if;

    perform set_config('test.uid','10000000-0000-0000-0000-000000000002',true),
            set_config('test.email','owner@example.test',true), set_config('test.admin','no',true);
    execute format('update public.%I set description=$1 where id=$2',
      case item.kind when 'event' then 'recommended_events' else 'recommended_attractions' end
    ) using 'Revised by owner',item.item_id;
    perform set_config('test.uid','10000000-0000-0000-0000-000000000001',true),
            set_config('test.email','admin@example.test',true), set_config('test.admin','yes',true);
    current_version := public.admin_recommendation_report_detail(item.id)->>'review_version';
    if current_version is null or current_version=original then
      raise exception 'An author edit did not change the review version for %', item.kind;
    end if;
    begin
      perform public.admin_republish_reviewed_recommendation(item.id,current_version);
      raise exception 'A refreshed review skipped reuse permission for %',item.kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_reuse_approval_required' then raise; end if;
    end;
    perform public.admin_set_recommendation_reuse_permission(item.kind,item.item_id,'Updated permission','Updated credit');
    if (public.admin_recommendation_report_detail(item.id)->>'review_version') is distinct from current_version then
      raise exception 'Attribution bookkeeping changed the content version';
    end if;
    begin
      perform public.admin_republish_reviewed_recommendation(item.id,original);
      raise exception 'A stale review published % even after permission was renewed', item.kind;
    exception when invalid_parameter_value then
      if sqlerrm <> 'recommendation_review_version_changed' then raise; end if;
    end;
    if not exists(select from public.admin_list_recommendation_reports_page() q where q.id=item.id) then
      raise exception 'The stale review dismissed %', item.kind;
    end if;
  end loop;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000004',false),
       set_config('test.email','other-reader@example.test',false),
       set_config('test.admin','no',false);
do $$ begin
  if exists(select from public.recommended_events where id='version-fixture')
     or exists(select from public.recommended_attractions where id='version-fixture') then
    raise exception 'Rejected stale review exposed a revision';
  end if;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000001',false),
       set_config('test.email','admin@example.test',false),
       set_config('test.admin','yes',false);
select public.admin_republish_reviewed_recommendation(q.id,
  public.admin_recommendation_report_detail(q.id)->>'review_version')
from public.admin_list_recommendation_reports_page() q where q.item_id='version-fixture';
do $$ begin
  if exists(select from public.admin_list_recommendation_reports_page() q where q.item_id='version-fixture') then
    raise exception 'Successful versioned publication did not close both reports';
  end if;
end $$;

select set_config('test.uid','10000000-0000-0000-0000-000000000004',false),
       set_config('test.email','other-reader@example.test',false),
       set_config('test.admin','no',false);
do $$ begin
  if not exists(select from public.recommended_events where id='version-fixture' and is_approved and description='Revised by owner')
     or not exists(select from public.recommended_attractions where id='version-fixture' and is_approved and description='Revised by owner') then
    raise exception 'The published version is not visible to a normal reader';
  end if;
end $$;
reset role;
