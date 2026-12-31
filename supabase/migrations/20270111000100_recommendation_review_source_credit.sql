begin;

-- Add only descriptive fields to the existing admin-only read surfaces.
-- Do not return private permission evidence or change approval/version rules.
create function life_pilot_moderation.recommendation_source_review_payload(p_submission jsonb)
returns jsonb language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'import_source', public.life_pilot_recommendation_provenance(p_submission),
    'reuse_credit', nullif(btrim(p_submission->>'launch_reuse_credit'), '')
  );
$$;
revoke all on function life_pilot_moderation.recommendation_source_review_payload(jsonb)
  from public, anon, authenticated;

create or replace function life_pilot_moderation.material_review_payload(p_submission jsonb)
returns jsonb language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'name', p_submission->'name', 'description', p_submission->'description',
    'account', p_submission->'account', 'url', p_submission->'master_url',
    'cover', case when p_submission->>'master_graph_url' ~* '^https?://' then null else p_submission->'master_graph_url' end,
    'has_remote_cover', coalesce(p_submission->>'master_graph_url' ~* '^https?://', false),
    'sub_events', p_submission->'sub_events',
    'review_version', life_pilot_moderation.report_review_version(p_submission)
  ) || life_pilot_moderation.recommendation_source_review_payload(p_submission);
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
    )) || life_pilot_moderation.recommendation_source_review_payload(submission);
end;
$$;

notify pgrst, 'reload schema';
commit;
