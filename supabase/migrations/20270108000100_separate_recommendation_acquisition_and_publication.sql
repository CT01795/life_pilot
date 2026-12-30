begin;

-- Acquisition/temporary storage is approved per endpoint. Keep any prior
-- source-level reuse notes for reference, never as an item publication grant.
alter table life_pilot_moderation.approved_import_sources
  alter column reuse_evidence drop not null,
  add column allowed_queries text[] check (cardinality(allowed_queries) > 0);
comment on column life_pilot_moderation.approved_import_sources.acquisition_evidence is
  'Evidence allowing automated acquisition and temporary staging, including scope and retention limits.';
comment on column life_pilot_moderation.approved_import_sources.reuse_evidence is
  'Optional source notes; not a publication approval for any recommendation.';
comment on column life_pilot_moderation.approved_import_sources.allowed_queries is
  'Exact approved query strings without ?, or NULL only when permissions cover all used query variants.';

-- Multiple datasets can share a path. Approval for one query must not extend
-- to other categories at the same path; discovery, proxy and writes all use this.
create or replace function life_pilot_moderation.import_source_allowed(p_url text)
returns boolean language sql stable set search_path = ''
as $$
  select coalesce(p_url !~ '[[:cntrl:]#\\]', false) and exists (
    select from life_pilot_moderation.approved_import_sources s
    where s.endpoint = split_part(p_url, '?', 1) and s.enabled
      and (s.expires_at is null or s.expires_at > now())
      and (s.allowed_queries is null or (
        strpos(p_url, '?') > 0
        and substr(p_url, strpos(p_url, '?') + 1) = any(s.allowed_queries)
      ))
  );
$$;

-- Enforce the facts-only staging shape at the server too, including old
-- clients and every nested event. Keep the original page link, not cover art.
create function life_pilot_moderation.recommendation_import_draft(p_row jsonb)
returns jsonb language plpgsql immutable set search_path = ''
as $$
declare
  draft jsonb;
begin
  if jsonb_typeof(p_row) is distinct from 'object' then
    raise exception 'Event must be an object' using errcode = '22023';
  end if;
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb) into draft
  from jsonb_each(p_row)
  where key = any (array[
    'id','master_url','start_date','end_date','start_time','end_time',
    'country','city','location','name','type','fee','unit',
    'age_min','age_max','is_free','price_min','price_max','is_outdoor',
    'lat','lng','map_lat','map_lng'
  ]);
  return draft || jsonb_build_object(
    'description', '', 'master_graph_url', null, 'is_approved', false,
    'sub_events', case when jsonb_typeof(p_row->'sub_events') = 'array' then (
      select coalesce(jsonb_agg(life_pilot_moderation.recommendation_import_draft(child)
        order by position), '[]'::jsonb)
      from jsonb_array_elements(p_row->'sub_events') with ordinality c(child, position)
    ) else '[]'::jsonb end
  );
end;
$$;
revoke all on function life_pilot_moderation.recommendation_import_draft(jsonb)
  from public, anon, authenticated;

create or replace function public.life_pilot_import_public_events(p_source_url text, p_events jsonb)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  drafts jsonb;
begin
  if coalesce(auth.role(), '') <> 'service_role'
     and (auth.uid() is null or public.life_pilot_is_admin() is not true) then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if not life_pilot_moderation.import_source_allowed(p_source_url) then
    raise exception 'recommendation_import_source_not_approved' using errcode = '42501';
  end if;
  if jsonb_typeof(p_events) is distinct from 'array' then
    raise exception 'Events must be an array' using errcode = '22023';
  end if;
  if jsonb_array_length(p_events) not between 1 and 200 then
    raise exception 'Expected 1 to 200 events' using errcode = '22023';
  end if;
  select jsonb_agg(life_pilot_moderation.recommendation_import_draft(item) order by position)
    into drafts
  from jsonb_array_elements(p_events) with ordinality e(item, position);

  -- The existing writer assigns the system owner and source, checks duplicates
  -- and stores the drafts. Item-specific reuse and material review stay intact.
  return life_pilot_launch_private.life_pilot_import_public_events(p_source_url, drafts);
end;
$$;

notify pgrst, 'reload schema';
commit;
