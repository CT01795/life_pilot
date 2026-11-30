begin;

-- Only vendor analytics are plan-gated. Personal submissions and administrator
-- workflows retain their existing behavior.
create or replace function public.life_pilot_vendor_analytics_disabled()
returns boolean
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null or public.life_pilot_is_admin() then return false; end if;
  if not exists (
    select 1 from auth.users u where u.id = v_user
      and u.raw_user_meta_data ->> 'account_type' = 'vendor'
  ) and not exists (
    select 1 from public.vendor_accounts account where account.user_id = v_user
  ) then return false; end if;
  return coalesce((public.life_pilot_vendor_entitlement(
    v_user, public.life_pilot_user_email()
  ) ->> 'analytics_days')::integer, 0) <= 0;
end;
$$;

revoke all on function public.life_pilot_vendor_analytics_disabled()
  from public, anon, authenticated;

-- Preserve each installed function's signature, permissions, validation and
-- query implementation. Fail rather than replace a different live definition.
do $migration$
declare
  v_patch record;
  v_rpc regprocedure;
  v_definition text;
begin
  -- The SQL Editor may receive this file with Windows CRLF line endings.
  -- Normalize both the installed definition and the pasted patch fragments.
  for v_patch in
  select signature,
    replace(before_text, chr(13), '') as before_text,
    replace(after_text, chr(13), '') as after_text
  from (values
    (
      'public.get_my_content_performance_page(boolean,text,boolean,timestamptz,timestamptz,integer,integer,boolean)',
      $old$  p_offset:=greatest(coalesce(p_offset,0),0);$old$,
      $new$  if public.life_pilot_vendor_analytics_disabled() then
    raise exception 'vendor_analytics_unavailable' using errcode = '42501';
  end if;
  p_offset:=greatest(coalesce(p_offset,0),0);$new$
    ),
    (
      'public.get_my_vendor_dashboard_metrics(timestamptz)',
      $old$    'totals', jsonb_build_object(
      'page_views', coalesce(v_aggregate.page_views, 0),
      'card_clicks', coalesce(v_aggregate.card_clicks, 0),
      'registration_clicks', coalesce(v_aggregate.registration_clicks, 0),
      'saves', coalesce(v_aggregate.saves, 0),
      'like_counts', coalesce(v_aggregate.like_counts, 0),
      'dislike_counts', coalesce(v_aggregate.dislike_counts, 0)
    ),$old$,
      $new$    'totals', case when public.life_pilot_vendor_analytics_disabled()
      then '{}'::jsonb else jsonb_build_object(
      'page_views', coalesce(v_aggregate.page_views, 0),
      'card_clicks', coalesce(v_aggregate.card_clicks, 0),
      'registration_clicks', coalesce(v_aggregate.registration_clicks, 0),
      'saves', coalesce(v_aggregate.saves, 0),
      'like_counts', coalesce(v_aggregate.like_counts, 0),
      'dislike_counts', coalesce(v_aggregate.dislike_counts, 0)
    ) end,$new$
    ),
    (
      'public.life_pilot_cached_vendor_dashboard_metrics(timestamptz,boolean)',
      $old$  if not coalesce(p_force_refresh, false) then$old$,
      $new$  -- Do not return pre-downgrade metrics or cache suppressed metrics.
  if public.life_pilot_vendor_analytics_disabled() then
    if coalesce(p_force_refresh, false) then
      perform public.life_pilot_rebuild_vendor_dashboard_aggregate(v_email);
    end if;
    return public.get_my_vendor_dashboard_metrics(p_day_start);
  end if;

  if not coalesce(p_force_refresh, false) then$new$
    )
  ) as replacements(signature, before_text, after_text)
  loop
    v_rpc := to_regprocedure(v_patch.signature);
    if v_rpc is null then raise exception 'vendor_analytics_rpc_missing:%', v_patch.signature; end if;
    v_definition := replace(pg_get_functiondef(v_rpc), chr(13), '');
    if strpos(v_definition, v_patch.after_text) > 0 then continue; end if;
    if length(v_definition) - length(replace(v_definition, v_patch.before_text, ''))
      <> length(v_patch.before_text) then
      raise exception 'vendor_analytics_rpc_definition_changed:%', v_patch.signature;
    end if;
    execute replace(v_definition, v_patch.before_text, v_patch.after_text);
  end loop;

end;
$migration$;

notify pgrst, 'reload schema';
commit;
