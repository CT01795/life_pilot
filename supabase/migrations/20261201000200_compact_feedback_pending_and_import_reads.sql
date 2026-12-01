begin;

create or replace function public.get_feedback_summary_page(
  p_statuses text[],
  p_before_created_at timestamptz default null,
  p_before_id bigint default null,
  p_limit integer default 51
)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select coalesce(jsonb_agg(to_jsonb(page_rows) order by page_rows.created_at desc nulls last, page_rows.id desc), '[]'::jsonb)
  from (
    select
      f.id,
      f.subject,
      left(coalesce(f.content, ''), 240) as content,
      char_length(coalesce(f.content, '')) <= 240 as content_loaded,
      coalesce(cardinality(f.screenshot_paths), 0) > 0 as has_screenshots,
      f.created_by,
      f.created_at,
      f.is_ok,
      f.deal_by,
      f.deal_at,
      f.status
    from public.feedback f
    where case
      when f.status is not null then f.status = any(p_statuses)
      when f.is_ok is true then 'completed' = any(p_statuses)
      else 'pending' = any(p_statuses)
    end
      and (
        p_before_id is null
        or (p_before_created_at is null and f.created_at is null and f.id < p_before_id)
        or (p_before_created_at is not null and (
          f.created_at < p_before_created_at
          or (f.created_at = p_before_created_at and f.id < p_before_id)
          or f.created_at is null
        ))
      )
    order by f.created_at desc nulls last, f.id desc
    limit least(greatest(coalesce(p_limit, 51), 1), 101)
  ) page_rows;
$$;

revoke all on function public.get_feedback_summary_page(text[],timestamptz,bigint,integer) from public, anon;
grant execute on function public.get_feedback_summary_page(text[],timestamptz,bigint,integer) to authenticated, service_role;

create or replace function public.get_my_visible_ledger_pending_counts(
  p_kind text, p_account_ids text[]
)
returns table(account_id text, pending_count bigint)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'authentication_required' using errcode = '42501'; end if;
  if p_kind is null or p_kind not in ('accounting', 'points')
      or coalesce(cardinality(p_account_ids), 0) > 100 then
    raise exception 'invalid_pending_count_request' using errcode = '22023';
  end if;
  return query
    select ids.id, public.get_my_ledger_account_pending_count(p_kind, ids.id)
    from (select distinct unnest(p_account_ids) as id) ids
    where nullif(trim(ids.id), '') is not null
    order by ids.id;
end;
$$;

-- Mirror the identity rules of the final import but do not claim or write rows.
-- Returns only zero-based candidate positions; no stored event is exposed.
create or replace function public.get_public_event_duplicate_candidate_indices(p_candidates jsonb)
returns setof integer
language plpgsql stable security definer set search_path = '' set timezone = 'UTC'
as $$
begin
  if auth.uid() is null or nullif(public.life_pilot_user_email(), '') is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_candidates) is distinct from 'array' or jsonb_array_length(p_candidates) > 200 then
    raise exception 'invalid_public_event_candidates' using errcode = '22023';
  end if;
  return query
  with candidates as materialized (
    select (ordinality - 1)::integer as idx, value as item,
      public.life_pilot_import_identity(value) as identity,
      public.life_pilot_import_time(value ->> 'start_time') as starts
    from jsonb_array_elements(p_candidates) with ordinality
  ), checked as (
    select *, (identity ->> 1)::date::timestamptz as day_start
    from candidates
  )
  select c.idx from checked c
  where exists (
    select 1
    from public.recommended_events_deleted d
    cross join lateral (select public.life_pilot_import_identity(jsonb_build_object(
      'name', d.name, 'start_date', d.start_date, 'city', d.city, 'location', d.location
    )) identity) di
    where d.start_date >= c.day_start and d.start_date < c.day_start + interval '1 day'
      and (
        (di.identity = c.identity and (c.starts = ''
          or public.life_pilot_import_time(d.start_time::text) = c.starts))
        or (
          di.identity -> 1 = c.identity -> 1
          and di.identity -> 2 = c.identity -> 2
          and di.identity -> 3 = c.identity -> 3
          and (
            trim(d.id::text) = nullif(trim(c.item ->> 'id'), '')
            or (nullif(trim(c.item ->> 'master_url'), '') = trim(d.master_url)
                and public.life_pilot_import_time(d.start_time::text) = c.starts)
          )
        )
      )
  ) or exists (
    select 1
    from public.recommended_events e
    cross join lateral (select public.life_pilot_import_identity(jsonb_build_object(
      'name', e.name, 'start_date', e.start_date, 'city', e.city, 'location', e.location
    )) identity) ei
    where e.start_date >= c.day_start and e.start_date < c.day_start + interval '1 day'
      and (
        (ei.identity = c.identity and (c.starts = ''
          or public.life_pilot_import_time(e.start_time) = c.starts))
        or (trim(e.id::text) = nullif(trim(c.item ->> 'id'), '')
          and ei.identity -> 1 = c.identity -> 1
          and ei.identity -> 2 = c.identity -> 2
          and ei.identity -> 3 = c.identity -> 3)
      )
  )
  order by c.idx;
end;
$$;

revoke all on function public.get_my_visible_ledger_pending_counts(text,text[]),
  public.get_public_event_duplicate_candidate_indices(jsonb) from public, anon;
grant execute on function public.get_my_visible_ledger_pending_counts(text,text[]),
  public.get_public_event_duplicate_candidate_indices(jsonb) to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
