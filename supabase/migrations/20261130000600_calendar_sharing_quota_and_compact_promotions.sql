begin;

-- This panel needs only one resource's usage; do not run the full bootstrap.
create or replace function public.get_my_calendar_sharing_panel()
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $function$
declare
  v_panel jsonb;
  v_share_usage jsonb;
begin
  if auth.uid() is null then raise exception 'authentication_required' using errcode = '42501'; end if;
  v_panel := public.get_my_calendar_sharing_summary();
  begin
    if not public.life_pilot_is_admin() and public.life_pilot_has_plan_configuration('cloud') then
      v_share_usage := jsonb_build_object('resource', 'calendar_shares',
        'used', public.life_pilot_my_usage('calendar_shares'),
        'quota', case when exists (select 1 from public.get_quota_free_period() p where p.is_active)
          then -1 else public.life_pilot_plan_limit('calendar_shares') end);
    end if;
  exception when others then
    -- Invitations remain readable when quota presentation is unavailable.
    -- NULL is deliberately distinct from a successful zero-usage result.
    v_share_usage := null;
  end;
  return v_panel || jsonb_build_object('share_usage', v_share_usage);
end;
$function$;

create or replace function public.get_my_subscription_bootstrap_v2(p_storage_plan text default 'cloud')
returns jsonb
language plpgsql security definer
set search_path = ''
as $function$
declare
  v_bootstrap jsonb := public.get_my_subscription_bootstrap(p_storage_plan);
  v_local_free_name text;
  v_periods jsonb;
begin
  if auth.uid() is not null and coalesce(
    (select u.raw_user_meta_data ->> 'account_type' from auth.users u where u.id = auth.uid()), 'personal'
  ) <> 'vendor' then
    select p.version_name into v_local_free_name
    from public.subscription_pricing_versions p
    where p.storage_plan = 'local' and p.quarterly_price_twd = 0
      and p.is_active and p.effective_at <= now()
    order by p.effective_at desc, p.id desc limit 1;
  end if;

  if not public.life_pilot_is_admin() then
    -- Keep the same winning active period and the first future boundary.
    -- Returning the selected original rows preserves older App timers too.
    with enabled as materialized (
      select r.period, r.position, (r.period->>'starts_at')::timestamptz as starts_at,
        (r.period->>'ends_at')::timestamptz as ends_at
      from jsonb_array_elements(v_bootstrap->'quota_free_periods') with ordinality as r(period, position)
      where r.period->>'enabled' = 'true'
    ), active as (
      select position from enabled where period->>'is_active' = 'true' order by position limit 1
    ), next_boundary as (
      select position from enabled
      cross join lateral (values (starts_at), (ends_at)) boundary(boundary_at)
      where boundary.boundary_at > now()
      order by boundary.boundary_at, position limit 1
    )
    select coalesce(jsonb_agg(period order by position), '[]'::jsonb) into v_periods
    from enabled where position in (select position from active union select position from next_boundary);
    v_bootstrap := v_bootstrap || jsonb_build_object('quota_free_periods', v_periods);
  end if;

  return v_bootstrap || jsonb_build_object('local_free_version_name', v_local_free_name);
end;
$function$;

revoke all on function public.get_my_calendar_sharing_panel(),
  public.get_my_subscription_bootstrap_v2(text) from public, anon;
grant execute on function public.get_my_calendar_sharing_panel() to authenticated, service_role;
grant execute on function public.get_my_subscription_bootstrap_v2(text) to authenticated;
notify pgrst, 'reload schema';
commit;
