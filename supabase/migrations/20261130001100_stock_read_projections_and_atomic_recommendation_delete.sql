begin;

create or replace function public.has_stock_prediction_for_day(p_day date)
returns boolean
language sql stable security invoker set search_path = ''
as $$
  select exists (
    select 1 from public.stock_predicted s
    where s.date >= (p_day::timestamp at time zone 'UTC')
      and s.date < ((p_day + 1)::timestamp at time zone 'UTC')
      and case when jsonb_typeof(s.data::jsonb) = 'array'
               then jsonb_array_length(s.data::jsonb) > 0 else false end
  );
$$;

create or replace function public.get_stock_futures_comparison(
  p_day date, p_lookback_days integer default 14
)
returns jsonb
language sql stable security invoker set search_path = ''
as $$
  with current_rows as materialized (
    select f.product_name, f.identity_type, f.oi_long_qty, f.oi_short_qty, f.oi_net_qty
    from public.futures_institutional f where f.date = p_day::timestamptz
  ), previous_date as (
    select f.date from public.futures_institutional f
    where exists (select 1 from current_rows)
      and f.date < p_day::timestamptz
      and f.date >= (p_day - least(greatest(coalesce(p_lookback_days, 14), 1), 14))::timestamptz
    order by f.date desc limit 1
  ), previous_rows as (
    select f.product_name, f.identity_type, f.oi_long_qty, f.oi_short_qty, f.oi_net_qty
    from public.futures_institutional f join previous_date p on p.date = f.date
  )
  select jsonb_build_object(
    'current', coalesce((select jsonb_agg(to_jsonb(c) order by c.product_name, c.identity_type)
                        from current_rows c), '[]'::jsonb),
    'previous', coalesce((select jsonb_agg(to_jsonb(p) order by p.product_name, p.identity_type)
                         from previous_rows p), '[]'::jsonb)
  );
$$;

create or replace function public.delete_my_recommended_content(
  p_kind text, p_id text, p_expected_account text
)
returns void
language plpgsql volatile security invoker set search_path = ''
as $$
declare
  v_owner text := public.life_pilot_user_email();
  v_admin boolean := coalesce(public.life_pilot_is_admin(), false);
  v_deleted jsonb;
  v_approved boolean;
  v_was_approved boolean;
  v_columns text;
  v_event_id public.recommended_events.id%type;
  v_place_id public.recommended_attractions.id%type;
begin
  if auth.uid() is null or nullif(v_owner, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if lower(trim(p_expected_account)) is distinct from v_owner then
    raise exception 'recommendation_account_changed' using errcode = '42501';
  end if;
  if p_kind is null or p_kind not in ('event', 'place') or nullif(trim(p_id), '') is null then
    raise exception 'invalid_recommended_content' using errcode = '22023';
  end if;

  if p_kind = 'event' then
    v_event_id := p_id;
    -- Serialize with public imports so neither side can miss the tombstone.
    perform pg_advisory_xact_lock(hashtext('life_pilot_public_import'));
    delete from public.recommended_events e
    where e.id = v_event_id and (v_admin or (
      lower(trim(e.account)) = v_owner and e.is_approved is not true and e.was_approved is false
    ))
    returning to_jsonb(e) into v_deleted;
    if v_deleted is null and not v_admin then
      select e.is_approved, e.was_approved into v_approved, v_was_approved
      from public.recommended_events e where e.id = v_event_id and lower(trim(e.account)) = v_owner;
    end if;
  else
    v_place_id := p_id;
    delete from public.recommended_attractions a
    where a.id = v_place_id and (v_admin or (
      lower(trim(a.account)) = v_owner and a.is_approved is not true and a.was_approved is false
    ))
    returning to_jsonb(a) into v_deleted;
    if v_deleted is null and not v_admin then
      select a.is_approved, a.was_approved into v_approved, v_was_approved
      from public.recommended_attractions a where a.id = v_place_id and lower(trim(a.account)) = v_owner;
    end if;
  end if;

  if v_deleted is null then
    if v_approved is true then raise exception 'recommended_content_published'; end if;
    if v_was_approved is true then raise exception 'recommended_content_previously_published'; end if;
    raise exception 'recommended_content_not_deletable';
  end if;

  if p_kind = 'event' then
    -- Only copy actual source columns. Archive-only defaults and generated
    -- columns remain owned by the archive table.
    select string_agg(format('%I', a.attname), ', ' order by a.attnum)
    into v_columns from pg_catalog.pg_attribute a
    where a.attrelid = 'public.recommended_events_deleted'::regclass
      and a.attnum > 0 and not a.attisdropped and a.attgenerated = ''
      and a.attidentity = '' and v_deleted ? a.attname::text;
    if v_columns is null then raise exception 'recommendation_archive_schema_mismatch'; end if;
    execute format(
      'insert into public.recommended_events_deleted (%1$s) select %1$s
       from jsonb_populate_record(null::public.recommended_events_deleted, $1)',
      v_columns
    ) using v_deleted;
  end if;
end;
$$;

revoke all on function public.has_stock_prediction_for_day(date),
  public.get_stock_futures_comparison(date,integer),
  public.delete_my_recommended_content(text,text,text) from public, anon;
grant execute on function public.has_stock_prediction_for_day(date),
  public.get_stock_futures_comparison(date,integer),
  public.delete_my_recommended_content(text,text,text) to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
