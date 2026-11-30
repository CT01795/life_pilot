begin;

-- Keep the existing filters and authorization, but project only Excel fields.
create or replace function public.get_event_excel_export(p_table text, p_payload json)
returns setof jsonb
language plpgsql stable security invoker
set search_path = ''
as $function$
declare
  v_rpc text := case p_table
    when 'recommended_events' then 'get_filtered_recommended_events'
    when 'recommended_attractions' then 'get_filtered_recommended_attractions'
    when 'memory_trace' then 'get_filtered_memory_trace'
    when 'calendar_events' then 'get_filtered_calendar_events'
  end;
begin
  if auth.uid() is null then raise exception 'authentication_required' using errcode = '42501'; end if;
  if v_rpc is null then raise exception 'unsupported_event_export' using errcode = '22023'; end if;
  if json_typeof(p_payload) is distinct from 'object' then
    raise exception 'invalid_event_export_payload' using errcode = '22023';
  end if;
  return query execute format($query$
    select jsonb_build_object(
      'id', e.id, 'name', e.name, 'type', e.type, 'city', e.city, 'location', e.location,
      'start_date', e.start_date, 'start_time', e.start_time,
      'end_date', e.end_date, 'end_time', e.end_time,
      'description', e.description, 'unit', e.unit, 'age_min', e.age_min, 'age_max', e.age_max,
      'is_free', e.is_free, 'price_min', e.price_min, 'price_max', e.price_max,
      'is_outdoor', e.is_outdoor, 'master_url', e.master_url, 'sub_events', coalesce((
        select jsonb_agg((select jsonb_object_agg(field.key, field.value)
          from jsonb_each(child.item) field
          where field.key in ('id','name','type','city','location','start_date','start_time',
            'end_date','end_time','description','unit','age_min','age_max','is_free',
            'price_min','price_max','is_outdoor','master_url')) order by child.position)
        from jsonb_array_elements(case when jsonb_typeof(e.sub_events) = 'array'
          then e.sub_events else '[]'::jsonb end) with ordinality as child(item, position)
        where jsonb_typeof(child.item) = 'object'
      ), '[]'::jsonb))
    from public.%I($1) with ordinality as e
    order by e.ordinality
  $query$, v_rpc) using (p_payload::jsonb || jsonb_build_object('table_name', p_table))::json;
end;
$function$;

create or replace function public.create_business_plan_with_detail(
  p_plan_id uuid, p_title text, p_template_id uuid
)
returns jsonb
language plpgsql security invoker
set search_path = ''
as $function$
declare
  v_id uuid;
  v_detail jsonb;
begin
  v_id := public.create_business_plan_from_template(p_plan_id, p_title, p_template_id);
  v_detail := public.get_business_plan_detail(v_id);
  if v_detail is null or jsonb_typeof(v_detail) <> 'object' or v_detail->>'id' is distinct from v_id::text then
    raise exception 'business_plan_detail_missing';
  end if;
  return v_detail;
end;
$function$;

revoke all on function public.get_event_excel_export(text, json),
  public.create_business_plan_with_detail(uuid, text, uuid) from public, anon;
grant execute on function public.get_event_excel_export(text, json),
  public.create_business_plan_with_detail(uuid, text, uuid) to authenticated, service_role;
notify pgrst, 'reload schema';
commit;
