begin;

create or replace function public.get_my_mutated_resource_usage(p_resource text)
returns bigint language plpgsql stable security definer set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_resource is null or p_resource not in ('accounting_detail','point_record_detail','game_questions') then
    raise exception 'invalid_usage_resource' using errcode = '22023';
  end if;
  return public.life_pilot_my_usage(p_resource);
end;
$$;

-- Use the complete, owner-scoped export. One JSON envelope prevents the REST
-- row cap from separating the page metadata from the rows.
create or replace function public.export_my_cloud_data_for_local_page(
  p_after jsonb default null, p_limit integer default 1000
)
returns jsonb language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_limit integer := least(greatest(coalesce(p_limit, 1000), 1), 1000);
  v_page jsonb;
  v_repeated_boundary boolean;
begin
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_after is not null and (
    jsonb_typeof(p_after) is distinct from 'object'
    or nullif(trim(p_after ->> 'table_name'), '') is null
    or nullif(trim(p_after ->> 'id'), '') is null
  ) then
    raise exception 'invalid_transfer_cursor' using errcode = '22023';
  end if;

  with candidates as materialized (
    select x.table_name collate "C" as table_name, x.record,
      (x.record ->> 'id') collate "C" as record_id
    from public.export_my_cloud_data_for_local() x
    where p_after is null or (x.table_name collate "C", (x.record ->> 'id') collate "C") >
      (p_after ->> 'table_name', p_after ->> 'id')
    order by table_name nulls first, record_id nulls first
    limit v_limit + 1
  ), numbered as (
    select *, row_number() over (order by table_name nulls first, record_id nulls first) as row_no
    from candidates
  )
  select jsonb_build_object(
    'rows', coalesce(jsonb_agg(jsonb_build_object('table_name',table_name,'record',record)
      order by row_no) filter (where row_no <= v_limit), '[]'::jsonb),
    'next_cursor', case when count(*) > v_limit then
      jsonb_build_object('table_name', max(table_name) filter (where row_no = v_limit),
        'id', max(record_id) filter (where row_no = v_limit)) end
  ),
  count(*) > v_limit and
    (max(table_name) filter (where row_no = v_limit), max(record_id) filter (where row_no = v_limit)) =
    (max(table_name) filter (where row_no = v_limit + 1), max(record_id) filter (where row_no = v_limit + 1))
  into v_page, v_repeated_boundary from numbered;
  if v_repeated_boundary then raise exception 'duplicate_transfer_cursor'; end if;
  return v_page;
end;
$$;

revoke all on function public.get_my_mutated_resource_usage(text),
  public.export_my_cloud_data_for_local_page(jsonb,integer) from public, anon;
grant execute on function public.get_my_mutated_resource_usage(text),
  public.export_my_cloud_data_for_local_page(jsonb,integer) to authenticated;
notify pgrst, 'reload schema';
commit;
