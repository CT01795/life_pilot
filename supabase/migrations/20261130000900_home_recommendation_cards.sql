begin;

create or replace function public.get_home_recommendation_cards(
  p_event_city text,
  p_place_city text,
  p_limit integer default 5
)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'events', case when p_event_city is null then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', event_row.id,
        'name', event_row.name,
        'start_date', event_row.start_date,
        'end_date', event_row.end_date,
        'start_time', event_row.start_time,
        'end_time', event_row.end_time,
        'country', event_row.country,
        'city', event_row.city,
        'location', event_row.location,
        'type', event_row.type,
        'is_free', event_row.is_free,
        'master_url', event_row.master_url
      ) order by event_row.ordinality)
      from public.get_home_recommended_events(
        p_event_city,
        least(greatest(coalesce(p_limit, 5), 1), 50)
      ) with ordinality event_row
    ), '[]'::jsonb) end,
    'places', case when p_place_city is null then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', place_row.id,
        'name', place_row.name,
        'start_date', place_row.start_date,
        'end_date', place_row.end_date,
        'start_time', place_row.start_time,
        'end_time', place_row.end_time,
        'country', place_row.country,
        'city', place_row.city,
        'location', place_row.location,
        'type', place_row.type,
        'is_free', place_row.is_free,
        'master_url', place_row.master_url
      ) order by place_row.ordinality)
      from public.get_home_recommended_places(
        p_place_city,
        least(greatest(coalesce(p_limit, 5), 1), 50)
      ) with ordinality place_row
    ), '[]'::jsonb) end
  );
$$;

revoke all on function public.get_home_recommendation_cards(text,text,integer)
  from public, anon;
grant execute on function public.get_home_recommendation_cards(text,text,integer)
  to authenticated, service_role;

-- The copy path only exposes the description of a currently published source.
-- SECURITY INVOKER keeps table visibility and caller privileges in effect.
create or replace function public.get_home_recommendation_description(
  p_kind text, p_source_id text
)
returns text language plpgsql stable security invoker set search_path = '' as $$
declare
  v_description text;
begin
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if nullif(trim(p_source_id), '') is null or
     p_kind is null or p_kind not in ('event', 'place') then
    raise exception 'invalid_recommendation_source' using errcode = '22023';
  end if;
  if p_kind = 'event' then
    select e.description into v_description from public.recommended_events e
    where e.id::text = p_source_id and e.is_approved is true;
  else
    select a.description into v_description from public.recommended_attractions a
    where a.id::text = p_source_id and a.is_approved is true;
  end if;
  if not found then
    raise exception 'recommendation_unavailable' using errcode = '42501';
  end if;
  return v_description;
end;
$$;

create or replace function public.add_my_home_recommendation_to_calendar(
  p_kind text, p_source_id text, p_event jsonb, p_day_start timestamptz,
  p_day_end timestamptz, p_allow_duplicate boolean default false
)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  v_description text;
  v_result jsonb;
begin
  if jsonb_typeof(p_event) is distinct from 'object' then
    raise exception 'invalid_calendar_copy' using errcode = '22023';
  end if;
  v_description := public.get_home_recommendation_description(p_kind, p_source_id);
  v_result := public.add_my_recommendation_to_calendar(
    p_kind, p_event || jsonb_build_object('description', v_description),
    p_day_start, p_day_end, p_allow_duplicate
  );
  if v_result ->> 'duplicate' = 'true' then
    return v_result;
  end if;
  return v_result || jsonb_build_object('description', v_description);
end;
$$;

revoke all on function public.get_home_recommendation_description(text,text),
  public.add_my_home_recommendation_to_calendar(text,text,jsonb,timestamptz,timestamptz,boolean)
  from public, anon;
grant execute on function public.get_home_recommendation_description(text,text),
  public.add_my_home_recommendation_to_calendar(text,text,jsonb,timestamptz,timestamptz,boolean)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
