begin;

create index recommendation_reports_pending_order_idx
  on life_pilot_moderation.reports (created_at, id) where reviewed_at is null;

create function public.admin_list_recommendation_reports_page(
  p_after_at timestamptz default null, p_after_id uuid default null
)
returns table(id uuid, label text, reason text, item_id text, kind text, created_at timestamptz)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if (p_after_at is null) <> (p_after_id is null) then
    raise exception 'invalid_recommendation_report_cursor' using errcode = '22023';
  end if;
  return query select r.id, r.label, r.reason, r.item_id, r.kind, r.created_at
  from life_pilot_moderation.reports r
  where r.reviewed_at is null
    and (p_after_at is null or (r.created_at, r.id) > (p_after_at, p_after_id))
  order by r.created_at, r.id limit 51;
end;
$$;

-- Separate a reviewed content version from the existing reuse-approval rules.
-- Metrics, publication state and attribution bookkeeping are not content edits.
create function life_pilot_moderation.report_review_version(p_submission jsonb)
returns text language sql immutable set search_path = ''
as $$
  select encode(sha256(convert_to((p_submission - array[
    'is_approved','launch_reuse_credit','like_counts','dislike_counts',
    'page_views','card_clicks','saves','registration_clicks'
  ])::text, 'UTF8')), 'hex');
$$;

create or replace function public.admin_recommendation_report_detail(p_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' set timezone = 'UTC'
as $$
declare
  item record;
  submission jsonb;
  author_id uuid;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind, r.item_id into item from life_pilot_moderation.reports r
  where r.id = p_id and r.reviewed_at is null;
  if not found then
    raise exception 'recommendation_report_unavailable' using errcode = '22023';
  end if;
  if item.kind = 'event' then
    select to_jsonb(e) into submission from public.recommended_events e where e.id = item.item_id;
  else
    select to_jsonb(e) into submission from public.recommended_attractions e where e.id = item.item_id;
  end if;
  if submission is null then return null; end if;
  select id into author_id from auth.users
  where lower(btrim(email)) = lower(btrim(submission->>'account'));
  return jsonb_build_object('name', submission->'name', 'description', submission->'description',
    'account', submission->'account', 'url', submission->'master_url',
    'cover', submission->'master_graph_url', 'sub_events', submission->'sub_events',
    'review_version', life_pilot_moderation.report_review_version(submission),
    'author_id', author_id, 'suspended', exists (
      select from life_pilot_moderation.posting_suspensions s where s.author = author_id
    ));
end;
$$;

create function public.admin_republish_reviewed_recommendation(
  p_id uuid, p_review_version text
)
returns void language plpgsql security definer set search_path = '' set timezone = 'UTC'
as $$
declare
  item record;
  relation text;
  submission jsonb;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind, r.item_id into item from life_pilot_moderation.reports r
  where r.id = p_id and r.reviewed_at is null;
  if not found then raise exception 'recommendation_report_unavailable' using errcode = '22023'; end if;
  relation := case item.kind when 'event' then 'recommended_events' else 'recommended_attractions' end;
  execute format('select to_jsonb(e) from public.%I e where id = $1 for update', relation)
    into submission using item.item_id;
  if submission is null then raise exception 'recommendation_unavailable' using errcode = '22023'; end if;
  if p_review_version is distinct from life_pilot_moderation.report_review_version(submission) then
    raise exception 'recommendation_review_version_changed' using errcode = '22023';
  end if;
  -- Keep the existing report, suspension and reuse checks under the same row lock.
  perform public.admin_republish_reported_recommendation(p_id);
end;
$$;

revoke all on function life_pilot_moderation.report_review_version(jsonb) from public, anon, authenticated;
revoke all on function public.admin_list_recommendation_reports_page(timestamptz,uuid),
  public.admin_republish_reviewed_recommendation(uuid,text) from public, anon, authenticated;
grant execute on function public.admin_list_recommendation_reports_page(timestamptz,uuid),
  public.admin_republish_reviewed_recommendation(uuid,text) to authenticated;

-- Keep the existing implementation internal; old clients cannot skip the version check.
revoke execute on function public.admin_republish_reported_recommendation(uuid)
  from public, anon, authenticated;

notify pgrst, 'reload schema';

commit;
