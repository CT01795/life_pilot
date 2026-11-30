begin;

do $audit$
declare
  v_name text;
begin
  if to_regprocedure('public.get_my_calendar_sharing_summary()') is null
     or to_regprocedure('public.get_my_sent_calendar_share_events(uuid)') is null
     or to_regprocedure('public.get_my_calendar_sharing_panel()') is null then
    raise exception 'calendar_sharing_replacement_missing';
  end if;
  foreach v_name in array array['get_my_calendar_sharing_bootstrap', 'get_my_shared_calendar_events'] loop
    if exists (
      select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      where n.nspname not in ('pg_catalog', 'information_schema')
        and p.proname <> v_name
        and not (n.nspname = 'public' and p.proname = 'get_my_calendar_sharing_bootstrap'
          and p.pronargs = 0 and v_name = 'get_my_shared_calendar_events')
        and strpos(lower(p.prosrc), v_name) > 0
    ) then raise exception 'calendar_sharing_legacy_routine_still_called:%', v_name; end if;
  end loop;
end;
$audit$;

-- Compatibility decision: apply only once old client builds are retired.
drop function if exists public.get_my_calendar_sharing_bootstrap() restrict;
drop function if exists public.get_my_shared_calendar_events() restrict;
notify pgrst, 'reload schema';
commit;
