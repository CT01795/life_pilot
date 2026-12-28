begin;

-- Restrictive policies combine with existing ownership and entitlement policies.
do $migration$
declare
  relation text;
begin
  foreach relation in array array[
    'stock_daily_price', 'stock_institutional',
    'futures_institutional', 'stock_date', 'stock_predicted'
  ] loop
    if pg_catalog.to_regclass('public.' || relation) is null then
      continue;
    end if;
    execute format('alter table public.%I enable row level security', relation);
    execute format(
      'create policy launch_administrators_only on public.%I as restrictive for all
       to anon, authenticated
       using (auth.uid() is not null and (select public.life_pilot_is_admin()) is true)
       with check (auth.uid() is not null and (select public.life_pilot_is_admin()) is true)',
      relation
    );
  end loop;
end
$migration$;

-- Existing SECURITY DEFINER reads can bypass RLS. Keep their signatures, defaults
-- and ownership rules behind a role check, and close direct access to the originals.
create schema life_pilot_launch_private;
revoke all on schema life_pilot_launch_private from public, anon, authenticated;

do $migration$
declare
  target record;
  arguments text;
  identity_arguments text;
  input_parameters text;
  result_type text;
  invoke text;
begin
  for target in
    select p.*
    from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prokind = 'f'
    and p.proname = any (array[
      'get_stock_futures_comparison', 'life_pilot_public_event_refresh',
      'life_pilot_import_public_events', 'get_missing_public_event_sources',
      'get_public_event_duplicate_candidate_indices'
    ])
  loop
    arguments := pg_catalog.pg_get_function_arguments(target.oid);
    identity_arguments := pg_catalog.oidvectortypes(target.proargtypes);
    result_type := pg_catalog.pg_get_function_result(target.oid);
    select coalesce(string_agg(format('$%s', argument), ', '), '')
      into input_parameters
      from generate_series(1, target.pronargs) argument;
    invoke := format('life_pilot_launch_private.%I(%s)', target.proname, input_parameters);
    invoke := case
      when target.proretset then 'return query select * from ' || invoke
      when result_type = 'void' then 'perform ' || invoke || '; return'
      else 'return ' || invoke
    end;

    execute format('alter function public.%I(%s) set schema life_pilot_launch_private',
                   target.proname, identity_arguments);
    execute format(
      'revoke all on function life_pilot_launch_private.%I(%s) from public, anon, authenticated',
      target.proname, identity_arguments
    );
    execute format($function$
      create function public.%I(%s) returns %s
      language plpgsql security definer set search_path = '' as $body$
      begin
        if coalesce(auth.role(), '') <> 'service_role'
           and (auth.uid() is null or public.life_pilot_is_admin() is not true) then
          raise exception 'administrator_required' using errcode = '42501';
        end if;
        %s;
      end;
      $body$
    $function$, target.proname, arguments, result_type, invoke);
    execute format('revoke all on function public.%I(%s) from public, anon',
                   target.proname, identity_arguments);
    execute format('grant execute on function public.%I(%s) to authenticated, service_role',
                   target.proname, identity_arguments);
  end loop;
end
$migration$;

notify pgrst, 'reload schema';
commit;
