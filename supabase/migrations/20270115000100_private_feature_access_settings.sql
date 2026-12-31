begin;

create table life_pilot_launch_private.feature_access_settings (
  singleton boolean primary key default true check (singleton),
  owner_email text not null check (owner_email <> '' and owner_email = lower(btrim(owner_email))),
  stock_for_admins boolean not null default false,
  handbook_for_admins boolean not null default false
);
revoke all on life_pilot_launch_private.feature_access_settings from public, anon, authenticated;
insert into life_pilot_launch_private.feature_access_settings(owner_email)
values ('minavi@alumni.nccu.edu.tw');

create function life_pilot_launch_private.private_feature_grants()
returns table (manage_access boolean, stock_for_admins boolean, handbook_for_admins boolean, stock boolean, handbook boolean)
language sql stable security definer set search_path = '' as $$
  select a.is_owner, s.stock_for_admins, s.handbook_for_admins,
         a.is_owner or (a.is_admin and s.stock_for_admins),
         a.is_owner or (a.is_admin and s.handbook_for_admins)
  from life_pilot_launch_private.feature_access_settings s
  join auth.users u on u.id = auth.uid()
    and lower(btrim(u.email)) = lower(btrim(auth.jwt()->>'email'))
    and u.email_confirmed_at is not null
    and (u.banned_until is null or u.banned_until <= now())
  cross join lateral (
    select lower(btrim(u.email)) = s.owner_email as is_owner,
           coalesce(u.raw_app_meta_data->>'role' = 'admin'
             and auth.jwt()->'app_metadata'->>'role' = 'admin', false) as is_admin
  ) a
  where s.singleton and auth.role() = 'authenticated'
    and u.is_anonymous is not true;
$$;
revoke all on function life_pilot_launch_private.private_feature_grants() from public, anon, authenticated;

create function public.get_private_feature_access()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce((
    select jsonb_build_object(
      'manage_access', g.manage_access, 'stock', g.stock, 'handbook', g.handbook
    ) || case when g.manage_access then jsonb_build_object(
      'stock_for_admins', g.stock_for_admins, 'handbook_for_admins', g.handbook_for_admins
    ) else '{}'::jsonb end
    from life_pilot_launch_private.private_feature_grants() g
  ), '{}'::jsonb);
$$;
create function public.set_private_feature_admin_access(p_feature text, p_enabled boolean)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from life_pilot_launch_private.private_feature_grants() where manage_access) then
    raise exception 'private_feature_owner_required' using errcode = '42501';
  end if;
  if p_feature is null or p_feature not in ('stock', 'handbook') or p_enabled is null then
    raise exception 'invalid_private_feature' using errcode = '22023';
  end if;
  update life_pilot_launch_private.feature_access_settings
    set stock_for_admins = case when p_feature = 'stock' then p_enabled else stock_for_admins end,
        handbook_for_admins = case when p_feature = 'handbook' then p_enabled else handbook_for_admins end
    where singleton;
  return public.get_private_feature_access();
end;
$$;

create function public.can_access_private_stock()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((select stock from life_pilot_launch_private.private_feature_grants()), false);
$$;
create or replace function public.can_access_private_family_handbook()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((select handbook from life_pilot_launch_private.private_feature_grants()), false);
$$;
revoke all on function public.get_private_feature_access(),
  public.set_private_feature_admin_access(text, boolean), public.can_access_private_stock(),
  public.can_access_private_family_handbook() from public, anon, authenticated;
grant execute on function public.get_private_feature_access(),
  public.set_private_feature_admin_access(text, boolean), public.can_access_private_stock(),
  public.can_access_private_family_handbook() to authenticated;

do $$
declare target text;
begin
  foreach target in array array['stock_daily_price', 'stock_institutional',
    'futures_institutional', 'stock_date', 'stock_predicted']
  loop
    if to_regclass('public.' || target) is null then continue; end if;
    -- Allow anon to evaluate the policy without granting it the helper RPC.
    execute format(
      'alter policy launch_administrators_only on public.%I to authenticated
        using ((select public.can_access_private_stock()))
        with check ((select public.can_access_private_stock()))', target);
    execute format(
      'create policy private_stock_no_anonymous_access on public.%I as restrictive
        for all to anon using (false) with check (false)', target);
  end loop;
end;
$$;

create or replace function public.get_stock_futures_comparison(
  p_day date, p_lookback_days integer default 14
) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(auth.role(), '') <> 'service_role'
      and not public.can_access_private_stock() then
    raise exception 'private_stock_access_required' using errcode = '42501';
  end if;
  return life_pilot_launch_private.get_stock_futures_comparison(p_day, p_lookback_days);
end;
$$;

notify pgrst, 'reload schema';
commit;
