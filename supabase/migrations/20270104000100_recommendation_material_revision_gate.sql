begin;
set local timezone = 'UTC';

-- Legacy readers still select the old columns. Store only cover data that
-- can be embedded; the original page URL (master_url) is a separate field.
create function life_pilot_moderation.safe_recommendation_cover(p_cover text)
returns text language sql immutable set search_path = ''
as $$
  select case when p_cover ~* '^[a-z0-9+/=]{16,}$' then p_cover end;
$$;

create function life_pilot_moderation.recommendation_children(
  p_children jsonb, p_for_comparison boolean
) returns jsonb language plpgsql immutable set search_path = ''
as $$
declare
  result jsonb;
begin
  if jsonb_typeof(p_children) is distinct from 'array' then
    return case when p_for_comparison then '[]'::jsonb end;
  end if;
  select coalesce(jsonb_agg(
    case when p_for_comparison then
      (child - array['sub_events','account','is_approved','was_approved',
        'launch_reuse_credit','launch_reviewed_cover','like_counts','dislike_counts',
        'page_views','card_clicks','saves','registration_clicks'])
      || jsonb_build_object('sub_events',
        life_pilot_moderation.recommendation_children(child->'sub_events', true))
    else
      case when child ? 'master_graph_url' then
        jsonb_set(child, '{master_graph_url}', coalesce(
          to_jsonb(life_pilot_moderation.safe_recommendation_cover(child->>'master_graph_url')),
          'null'::jsonb))
      else child end
      || case when child ? 'sub_events' then jsonb_build_object('sub_events',
        life_pilot_moderation.recommendation_children(child->'sub_events', false))
      else '{}'::jsonb end
    end order by position), '[]'::jsonb)
  into result
  from jsonb_array_elements(p_children) with ordinality as items(child, position)
  where jsonb_typeof(child) = 'object';
  return result;
end;
$$;

create function life_pilot_moderation.recommendation_material(p_row jsonb)
returns jsonb language sql immutable set search_path = ''
as $$
  select jsonb_build_array(p_row->'name', p_row->'description', p_row->'master_url',
    p_row->'master_graph_url',
    life_pilot_moderation.recommendation_children(p_row->'sub_events', true));
$$;

create or replace function life_pilot_moderation.enforce_material_review()
returns trigger language plpgsql security definer set search_path = '' set timezone = 'UTC'
as $$
declare
  checked boolean;
  edited boolean := false;
  input_row jsonb := to_jsonb(new);
  provenance text := public.life_pilot_recommendation_provenance(input_row);
begin
  if tg_op = 'UPDATE' then
    edited := life_pilot_moderation.recommendation_material(input_row)
      is distinct from life_pilot_moderation.recommendation_material(to_jsonb(old));
  end if;

  new.master_graph_url := life_pilot_moderation.safe_recommendation_cover(new.master_graph_url);
  new.sub_events := life_pilot_moderation.recommendation_children(new.sub_events, false);
  -- Don't turn a legacy external submission into an original one simply
  -- because the external cover was the last clue to its provenance.
  if provenance is not null
     and public.life_pilot_recommendation_provenance(to_jsonb(new)) is null then
    new.source := provenance;
  end if;

  if tg_op = 'UPDATE' and old.is_approved is true and edited then
    new.is_approved := false;
    -- A new external cover may be stripped back to NULL. It must not leave
    -- a reusable authorization for the pre-edit revision.
    delete from life_pilot_moderation.reuse_approvals a
    where a.kind = tg_argv[0] and a.item_id = new.id;
    new.launch_reuse_credit := null;
  end if;

  new.launch_reviewed_cover := false;
  if new.is_approved is not true then
    if tg_op = 'UPDATE' and old.is_approved is true then
      delete from life_pilot_moderation.material_reviews r
      where r.kind = tg_argv[0] and r.item_id = new.id;
    end if;
    return new;
  end if;

  if tg_op = 'UPDATE' and old.is_approved is true then
    new.launch_reviewed_cover := old.launch_reviewed_cover and new.master_graph_url is not null;
    return new;
  end if;

  -- The reuse gate ran before cleaning the cover. Check the stored revision
  -- too, so a publication never succeeds with permission for different data.
  if public.life_pilot_recommendation_provenance(to_jsonb(new)) is not null
     and not life_pilot_moderation.has_current_reuse_approval(tg_argv[0], to_jsonb(new)) then
    raise exception 'recommendation_reuse_approval_required' using errcode = '22023';
  end if;
  select exists(select from life_pilot_moderation.material_reviews r
    where r.kind = tg_argv[0] and r.item_id = new.id
      and r.review_version = life_pilot_moderation.report_review_version(to_jsonb(new))) into checked;
  if not checked then
    raise exception 'recommendation_material_review_required' using errcode = '22023';
  end if;
  new.launch_reviewed_cover := new.master_graph_url is not null;
  return new;
end;
$$;

do $migration$
declare target record;
begin
  for target in select * from (values ('recommended_events','event'),
    ('recommended_attractions','place')) as t(relation, kind)
  loop
    -- Previously published material that cannot be matched to a review, or
    -- whose cover must be stripped, returns to review. Keep the submission,
    -- its publication history, original link and moderation reports.
    execute format($sql$
      update public.%I e set is_approved = false
      where (e.is_approved is true and not exists (
        select 1 from life_pilot_moderation.material_reviews r
        where r.kind = %L and r.item_id = e.id
          and r.review_version = life_pilot_moderation.report_review_version(to_jsonb(e))
      ))
      or e.master_graph_url is distinct from life_pilot_moderation.safe_recommendation_cover(e.master_graph_url)
      or e.sub_events is distinct from life_pilot_moderation.recommendation_children(e.sub_events, false)
    $sql$, target.relation, target.kind);

    -- Keep old table/RPC response shapes. Older callers using invoker RPCs
    -- inherit the same restriction even if their query omitted is_approved.
    execute format($sql$
      create policy release_recommendation_material_visibility on public.%I
      as restrictive for select to anon, authenticated using (
        is_approved is true or (select public.life_pilot_is_admin()) is true
        or ((select auth.uid()) is not null
          and lower(btrim(account)) = nullif(lower(btrim((select auth.jwt())->>'email')), ''))
      )
    $sql$, target.relation);
  end loop;
end
$migration$;

revoke all on function life_pilot_moderation.safe_recommendation_cover(text),
  life_pilot_moderation.recommendation_children(jsonb,boolean),
  life_pilot_moderation.recommendation_material(jsonb) from public, anon, authenticated;

notify pgrst, 'reload schema';
commit;
