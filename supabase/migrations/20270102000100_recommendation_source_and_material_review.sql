begin;

-- No endpoint is approved without separately verified acquisition and reuse terms.
-- Query parameters may vary (such as date or page); approval is scoped to the
-- exact HTTPS endpoint, never the whole host. Keep evidence out of client reads.
create table life_pilot_moderation.approved_import_sources (
  endpoint text primary key check (endpoint ~ '^https://[a-z0-9.-]+/[^?#[:space:]\\]*$'),
  acquisition_evidence text not null check (length(btrim(acquisition_evidence)) > 0),
  reuse_evidence text not null check (length(btrim(reuse_evidence)) > 0),
  reviewed_at timestamptz not null default now(),
  expires_at timestamptz,
  enabled boolean not null default false
);
alter table life_pilot_moderation.approved_import_sources enable row level security;
revoke all on life_pilot_moderation.approved_import_sources from public, anon, authenticated;

create function life_pilot_moderation.import_source_allowed(p_url text)
returns boolean language sql stable set search_path = ''
as $$
  select coalesce(p_url !~ '[[:cntrl:]#\\]', false) and exists (
    select from life_pilot_moderation.approved_import_sources s
    where s.endpoint = split_part(p_url, '?', 1) and s.enabled
      and (s.expires_at is null or s.expires_at > now())
  );
$$;

create or replace function public.get_missing_public_event_sources(p_urls text[], p_start_date date)
returns text[] language plpgsql stable security definer set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and (auth.uid() is null or public.life_pilot_is_admin() is not true) then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  return life_pilot_launch_private.get_missing_public_event_sources(
    array(select u.url from unnest(p_urls) with ordinality u(url, position)
      where life_pilot_moderation.import_source_allowed(u.url) order by u.position),
    p_start_date
  );
end;
$$;

-- The new client requires this entry point, so absence of the migration does
-- not silently fall back to the older, unfiltered endpoint.
create function public.get_approved_missing_public_event_sources(p_urls text[], p_start_date date)
returns text[] language sql stable security invoker set search_path = ''
as $$ select public.get_missing_public_event_sources(p_urls, p_start_date); $$;

create function public.is_recommendation_import_source_approved(p_url text)
returns boolean language plpgsql stable security definer set search_path = ''
as $$
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  return life_pilot_moderation.import_source_allowed(p_url);
end;
$$;

create or replace function public.life_pilot_import_public_events(p_source_url text, p_events jsonb)
returns jsonb language plpgsql security definer set search_path = ''
as $$
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and (auth.uid() is null or public.life_pilot_is_admin() is not true) then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if not life_pilot_moderation.import_source_allowed(p_source_url) then
    raise exception 'recommendation_import_source_not_approved' using errcode = '42501';
  end if;
  return life_pilot_launch_private.life_pilot_import_public_events(p_source_url, p_events);
end;
$$;

create table life_pilot_moderation.material_reviews (
  kind text not null check (kind in ('event', 'place')),
  item_id text not null,
  review_version text not null,
  reviewer uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz not null default now(),
  primary key (kind, item_id)
);
alter table life_pilot_moderation.material_reviews enable row level security;
revoke all on life_pilot_moderation.material_reviews from public, anon, authenticated;

alter table public.recommended_events add column launch_reviewed_cover boolean not null default false;
alter table public.recommended_attractions add column launch_reviewed_cover boolean not null default false;

create or replace function life_pilot_moderation.report_review_version(p_submission jsonb)
returns text language sql immutable set search_path = ''
as $$
  select encode(sha256(convert_to((p_submission - array[
    'is_approved','launch_reuse_credit','launch_reviewed_cover','like_counts','dislike_counts',
    'page_views','card_clicks','saves','registration_clicks'
  ])::text, 'UTF8')), 'hex');
$$;

create function life_pilot_moderation.material_review_payload(p_submission jsonb)
returns jsonb language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'name', p_submission->'name', 'description', p_submission->'description',
    'account', p_submission->'account', 'url', p_submission->'master_url',
    'cover', case when p_submission->>'master_graph_url' ~* '^https?://' then null else p_submission->'master_graph_url' end,
    'has_remote_cover', coalesce(p_submission->>'master_graph_url' ~* '^https?://', false),
    'sub_events', p_submission->'sub_events',
    'review_version', life_pilot_moderation.report_review_version(p_submission)
  );
$$;

create function public.admin_recommendation_material_detail(p_kind text, p_item_id text)
returns jsonb language plpgsql stable security definer set search_path = '' set timezone = 'UTC'
as $$
declare item jsonb;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if p_kind = 'event' then
    select to_jsonb(e) into item from public.recommended_events e where e.id = p_item_id;
  elsif p_kind = 'place' then
    select to_jsonb(e) into item from public.recommended_attractions e where e.id = p_item_id;
  else raise exception 'invalid_recommendation_kind' using errcode = '22023';
  end if;
  if item is null then return null; end if;
  return life_pilot_moderation.material_review_payload(item);
end;
$$;

create function life_pilot_moderation.record_material_review(
  p_kind text, p_item_id text, p_version text, p_checks text[]
)
returns void language plpgsql set search_path = '' set timezone = 'UTC'
as $$
declare item jsonb;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if (array['body','cover','sub_events']::text[] <@ p_checks) is not true then
    raise exception 'recommendation_material_review_required' using errcode = '22023';
  end if;
  if p_kind = 'event' then
    select to_jsonb(e) into item from public.recommended_events e where e.id = p_item_id for update;
  elsif p_kind = 'place' then
    select to_jsonb(e) into item from public.recommended_attractions e where e.id = p_item_id for update;
  else raise exception 'invalid_recommendation_kind' using errcode = '22023';
  end if;
  if item is null then raise exception 'recommendation_unavailable' using errcode = '22023'; end if;
  if p_version is distinct from life_pilot_moderation.report_review_version(item) then
    raise exception 'recommendation_review_version_changed' using errcode = '22023';
  end if;
  insert into life_pilot_moderation.material_reviews(kind,item_id,review_version,reviewer)
  values (p_kind,p_item_id,p_version,auth.uid())
  on conflict (kind,item_id) do update set
    review_version=excluded.review_version, reviewer=excluded.reviewer, reviewed_at=now();
end;
$$;

create function life_pilot_moderation.enforce_material_review()
returns trigger language plpgsql security definer set search_path = '' set timezone = 'UTC'
as $$
declare checked boolean;
begin
  new.launch_reviewed_cover := false;
  if new.is_approved is not true then
    if tg_op='UPDATE' and old.is_approved is true then
      delete from life_pilot_moderation.material_reviews r
      where r.kind=tg_argv[0] and r.item_id=new.id;
    end if;
    return new;
  end if;
  select exists(select from life_pilot_moderation.material_reviews r
    where r.kind=tg_argv[0] and r.item_id=new.id
      and r.review_version=life_pilot_moderation.report_review_version(to_jsonb(new))) into checked;
  if not checked and (tg_op='INSERT' or old.is_approved is not true) then
    raise exception 'recommendation_material_review_required' using errcode = '22023';
  end if;
  -- A remote URL can change bytes after review. Only reviewed inline image data
  -- is rendered as a cover; keep the original event-page link independent.
  new.launch_reviewed_cover := checked and coalesce(new.master_graph_url ~* '^[a-z0-9+/=]{16,}$',false);
  return new;
end;
$$;

-- Run after the existing posting and reuse gates; neither is bypassed.
create trigger release_require_material_review before insert or update on public.recommended_events
  for each row execute function life_pilot_moderation.enforce_material_review('event');
create trigger release_require_material_review before insert or update on public.recommended_attractions
  for each row execute function life_pilot_moderation.enforce_material_review('place');

create function public.admin_publish_material_review(p_kind text,p_item_id text,p_review_version text,p_checks text[])
returns void language plpgsql security definer set search_path = '' set timezone = 'UTC'
as $$
begin
  perform life_pilot_moderation.record_material_review(p_kind,p_item_id,p_review_version,p_checks);
  if p_kind='event' then
    update public.recommended_events set is_approved=true where id=p_item_id;
  else
    update public.recommended_attractions set is_approved=true where id=p_item_id;
  end if;
end;
$$;

create function public.admin_republish_material_review(p_id uuid,p_review_version text,p_checks text[])
returns void language plpgsql security definer set search_path = '' set timezone = 'UTC'
as $$
declare item record;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind,r.item_id into item from life_pilot_moderation.reports r
  where r.id=p_id and r.reviewed_at is null;
  if not found then raise exception 'recommendation_report_unavailable' using errcode = '22023'; end if;
  perform life_pilot_moderation.record_material_review(item.kind,item.item_id,p_review_version,p_checks);
  perform public.admin_republish_reviewed_recommendation(p_id,p_review_version);
end;
$$;

revoke all on function public.get_approved_missing_public_event_sources(text[],date),
  public.is_recommendation_import_source_approved(text),
  public.admin_recommendation_material_detail(text,text),
  public.admin_publish_material_review(text,text,text,text[]),
  public.admin_republish_material_review(uuid,text,text[]) from public,anon,authenticated;
grant execute on function public.get_approved_missing_public_event_sources(text[],date) to authenticated,service_role;
grant execute on function public.admin_recommendation_material_detail(text,text),
  public.is_recommendation_import_source_approved(text),
  public.admin_publish_material_review(text,text,text,text[]),
  public.admin_republish_material_review(uuid,text,text[]) to authenticated;
revoke execute on function public.admin_republish_reviewed_recommendation(uuid,text) from public,anon,authenticated;
revoke all on function life_pilot_moderation.import_source_allowed(text),
  life_pilot_moderation.record_material_review(text,text,text,text[]),
  life_pilot_moderation.material_review_payload(jsonb),
  life_pilot_moderation.enforce_material_review() from public,anon,authenticated;

notify pgrst, 'reload schema';
commit;
