begin;

-- Match the full city selection before sorting and paginating. Keep previous
-- RPCs intact for clients using the original single-city search.
create or replace function public.get_my_memory_browser_summary_page_for_cities(
  p_expected_email text,
  p_terms jsonb,
  p_labels jsonb,
  p_from date,
  p_to date,
  p_cities text[],
  p_limit integer,
  p_offset integer
)
returns jsonb language plpgsql stable security invoker set search_path = '' as $$
declare
  v_email text := public.life_pilot_user_email();
  v_limit integer := least(50, greatest(1, coalesce(p_limit, 12)));
  v_offset integer := greatest(0, coalesce(p_offset, 0));
  v_result jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null
    or v_email is distinct from lower(trim(p_expected_email)) then
    raise exception 'account_changed' using errcode = '42501';
  end if;
  if jsonb_typeof(p_terms) is distinct from 'array' then
    raise exception 'invalid_memory_search_terms' using errcode = '22023';
  end if;

  with terms as materialized (
    select t.*
    from jsonb_to_recordset(p_terms) t(
      text text, age_min numeric, age_max numeric,
      price_min numeric, price_max numeric
    )
  ), cities as (
    select m.id, m.start_date, m.start_time, raw.city,
      case lower(raw.city)
        when 'hsinchu city' then '新竹' when 'hs' then '新竹'
        when 'new taipei city' then '新北' when 'ne' then '新北'
        when 'taipei city' then '台北' when 'ta' then '台北'
        when '中壢區' then '桃園' when '鼓山區' then '高雄'
        else left(replace(raw.city, '臺', '台'), 2)
      end as normalized
    from public.memory_trace m
    cross join lateral (select trim(replace(coalesce(m.city, ''), chr(8203), '')) city) raw
    where lower(trim(m.account)) = v_email
      and (p_from is null or (m.start_date is not null
           and coalesce(m.end_date, m.start_date)::date >= p_from))
      and (p_to is null or m.start_date::date <= p_to)
      and not exists (
        select 1 from terms t
        where not exists (
          select 1
          from (
            select jsonb_build_object(
              'city', m.city, 'location', m.location, 'name', m.name,
              'type', m.type, 'description', m.description, 'unit', m.unit,
              'is_free', m.is_free, 'is_outdoor', m.is_outdoor,
              'age_min', m.age_min, 'age_max', m.age_max,
              'price_min', m.price_min, 'price_max', m.price_max
            ) as item
            union all
            select child.value
            from jsonb_array_elements(
              case when jsonb_typeof(m.sub_events) = 'array' then m.sub_events
                   else '[]'::jsonb end
            ) child(value)
            where jsonb_typeof(child.value) = 'object'
          ) fields
          where strpos(lower(concat_ws(E'\n', item->>'city', item->>'location',
            item->>'name', item->>'type', item->>'description', item->>'unit',
            case item->>'is_free' when 'true' then p_labels->>'free'
                                  when 'false' then p_labels->>'pay' end,
            case item->>'is_outdoor' when 'true' then p_labels->>'outdoor'
                                     when 'false' then p_labels->>'indoor' end
          )), t.text) > 0
          or (
            t.age_min is not null
            and t.age_max >= coalesce(case when (item->>'age_min') ~ '^-?[0-9]+(\.[0-9]+)?$'
              then (item->>'age_min')::numeric end, 0)
            and t.age_min <= coalesce(case when (item->>'age_max') ~ '^-?[0-9]+(\.[0-9]+)?$'
              then (item->>'age_max')::numeric end, 999)
          )
          or (
            t.price_min is not null
            and t.price_max >= coalesce(case when (item->>'price_min') ~ '^-?[0-9]+(\.[0-9]+)?$'
              then (item->>'price_min')::numeric end, 0)
            and t.price_min <= coalesce(case when (item->>'price_max') ~ '^-?[0-9]+(\.[0-9]+)?$'
              then (item->>'price_max')::numeric end, 999999)
          )
        )
      )
  ), matches as materialized (
    select id, start_date, start_time,
      case when normalized in ('連江','基隆','台北','新北','桃園','新竹','苗栗',
        '台中','彰化','南投','雲林','嘉義','台南','高雄','屏東','宜蘭','花蓮',
        '台東','澎湖','金門') then normalized else city end as region
    from cities
  ), city_counts as (
    select region, count(*) as total
    from matches where v_offset = 0 and region <> '' group by region
  ), ids as materialized (
    select id, start_date, start_time from matches
    where coalesce(cardinality(p_cities), 0) = 0 or region = any(p_cities)
    order by start_date desc nulls last, start_time desc nulls last, id
    offset v_offset limit v_limit + 1
  ), page as (
    select * from ids
    order by start_date desc nulls last, start_time desc nulls last, id
    limit v_limit
  )
  select jsonb_build_object(
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', m.id,
        'account', m.account,
        'name', m.name,
        'country', m.country,
        'city', m.city,
        'location', m.location,
        'type', m.type,
        'unit', m.unit,
        'start_date', m.start_date,
        'end_date', m.end_date,
        'start_time', m.start_time,
        'end_time', m.end_time,
        'is_free', m.is_free,
        'is_outdoor', m.is_outdoor,
        'age_min', m.age_min,
        'age_max', m.age_max,
        'price_min', m.price_min,
        'price_max', m.price_max,
        'master_url', m.master_url,
        'map_lat', m.map_lat,
        'map_lng', m.map_lng,
        'description', left(m.description, 240),
        'master_graph_url', case when length(m.master_graph_url) <= 2048 and m.master_graph_url ~ '^https?://' then m.master_graph_url end
      ) order by p.start_date desc nulls last,
        p.start_time desc nulls last, p.id)
      from page p join public.memory_trace m on m.id = p.id
      where lower(trim(m.account)) = v_email
    ), '[]'::jsonb),
    'city_counts', coalesce((select jsonb_object_agg(region, total) from city_counts), '{}'::jsonb),
    'total', case when v_offset = 0 then (select count(*) from matches) else 0 end,
    'has_more', (select count(*) > v_limit from ids)
  ) into v_result;

  return v_result;
end;
$$;

create or replace function public.get_my_memory_browser_thumbnail_page_for_cities(
  p_expected_email text, p_terms jsonb, p_labels jsonb, p_from date, p_to date,
  p_cities text[], p_limit integer, p_offset integer
)
returns jsonb language plpgsql stable security invoker set search_path = '' as $$
declare
  result jsonb := public.get_my_memory_browser_summary_page_for_cities(
    p_expected_email, p_terms, p_labels, p_from, p_to, p_cities, p_limit, p_offset
  );
  projected jsonb;
begin
  select coalesce(jsonb_agg(
    case when nullif(m.thumbnail_base64, '') is not null
      then jsonb_set(item.value, '{master_graph_url}', to_jsonb(m.thumbnail_base64))
      else item.value end order by item.ordinal
  ), '[]'::jsonb)
  into projected
  from jsonb_array_elements(result->'events') with ordinality item(value, ordinal)
  left join public.memory_trace m
    on m.id::text = (item.value->>'id')
    and lower(trim(m.account)) = public.life_pilot_user_email();
  return jsonb_set(result, '{events}', projected);
end;
$$;

revoke all on function public.get_my_memory_browser_summary_page_for_cities(text,jsonb,jsonb,date,date,text[],integer,integer) from public, anon;
grant execute on function public.get_my_memory_browser_summary_page_for_cities(text,jsonb,jsonb,date,date,text[],integer,integer) to authenticated, service_role;
revoke all on function public.get_my_memory_browser_thumbnail_page_for_cities(text,jsonb,jsonb,date,date,text[],integer,integer) from public, anon;
grant execute on function public.get_my_memory_browser_thumbnail_page_for_cities(text,jsonb,jsonb,date,date,text[],integer,integer) to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
