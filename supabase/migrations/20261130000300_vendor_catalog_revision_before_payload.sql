begin;

create table if not exists public.life_pilot_vendor_catalog_revision (
  singleton boolean primary key default true check (singleton),
  revision uuid not null default pg_catalog.gen_random_uuid()
);
insert into public.life_pilot_vendor_catalog_revision (singleton)
values (true) on conflict (singleton) do nothing;
alter table public.life_pilot_vendor_catalog_revision enable row level security;
revoke all on public.life_pilot_vendor_catalog_revision from public, anon, authenticated;

create or replace function public.life_pilot_bump_vendor_catalog_revision()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  -- Mirror the active rows and projected fields in get_pricing_catalog(true).
  -- Usage markers and no-op writes must not invalidate display caches.
  if tg_op = 'INSERT' then
    if new.is_active is not true then return null; end if;
  elsif tg_op = 'DELETE' then
    if old.is_active is not true then return null; end if;
  elsif tg_op = 'UPDATE' then
    if (old.is_active is not true and new.is_active is not true)
      or row(old.is_active, old.id, old.plan_code, old.version_name, old.effective_at,
             old.quarterly_price_twd, old.billing_cycle, old.event_quota,
             old.attraction_quota, old.image_megabytes, old.analytics_days)
         is not distinct from
         row(new.is_active, new.id, new.plan_code, new.version_name, new.effective_at,
             new.quarterly_price_twd, new.billing_cycle, new.event_quota,
             new.attraction_quota, new.image_megabytes, new.analytics_days)
    then return null; end if;
  end if;

  update public.life_pilot_vendor_catalog_revision
  set revision = pg_catalog.gen_random_uuid() where singleton;
  return null;
end;
$function$;
revoke all on function public.life_pilot_bump_vendor_catalog_revision()
  from public, anon, authenticated;

drop trigger if exists life_pilot_vendor_catalog_row_changed on public.vendor_pricing_versions;
create trigger life_pilot_vendor_catalog_row_changed
after insert or update or delete on public.vendor_pricing_versions
for each row execute function public.life_pilot_bump_vendor_catalog_revision();

drop trigger if exists life_pilot_vendor_catalog_truncated on public.vendor_pricing_versions;
create trigger life_pilot_vendor_catalog_truncated
after truncate on public.vendor_pricing_versions
for each statement execute function public.life_pilot_bump_vendor_catalog_revision();

-- STABLE keeps the revision and the optional payload in the same snapshot.
create or replace function public.life_pilot_vendor_catalog_if_changed(p_known_version text)
returns jsonb
language plpgsql
stable security definer
set search_path = ''
as $function$
declare
  v_version text;
  v_plans jsonb;
begin
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  select 'revision:' || r.revision::text into strict v_version
  from public.life_pilot_vendor_catalog_revision r where r.singleton;

  if v_version is distinct from p_known_version then
    v_plans := coalesce(public.get_pricing_catalog(true) -> 'versions', '[]'::jsonb);
  end if;
  return jsonb_build_object('plans_version', v_version, 'plans', v_plans);
end;
$function$;
revoke all on function public.life_pilot_vendor_catalog_if_changed(text) from public, anon;
grant execute on function public.life_pilot_vendor_catalog_if_changed(text) to authenticated, service_role;

create or replace function public.get_my_vendor_dashboard_bootstrap(
  p_day_start timestamptz, p_force_refresh boolean,
  p_include_plans boolean, p_known_plans_version text
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  v_dashboard jsonb;
begin
  -- Keep the existing status, authorization and metrics path. The catalog
  -- is always omitted here and only read below when the revision changes.
  v_dashboard := public.get_my_vendor_dashboard_bootstrap(p_day_start, p_force_refresh, false);
  if coalesce(p_include_plans, true) then
    return v_dashboard || public.life_pilot_vendor_catalog_if_changed(p_known_plans_version);
  end if;
  return v_dashboard || jsonb_build_object('plans_version', null);
end;
$function$;
revoke all on function public.get_my_vendor_dashboard_bootstrap(timestamptz, boolean, boolean, text)
  from public, anon;
grant execute on function public.get_my_vendor_dashboard_bootstrap(timestamptz, boolean, boolean, text)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
