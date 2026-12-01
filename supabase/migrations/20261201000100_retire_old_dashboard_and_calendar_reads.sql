begin;

-- Apply only after all deployed clients have moved to the card and cursor RPCs.
do $audit$
declare
  v_new regprocedure;
  v_old regprocedure;
  v_name text;
  v_old_signature text;
  v_new_signature text;
begin
  for v_old_signature, v_new_signature in
    values
      ('public.get_home_recommendations(text,text,integer)',
       'public.get_home_recommendation_cards(text,text,integer)'),
      ('public.get_my_sent_calendar_share_events(uuid)',
       'public.get_my_sent_calendar_share_event_page(uuid,jsonb,integer)')
  loop
    v_new := to_regprocedure(v_new_signature);
    if v_new is null or not has_function_privilege('authenticated', v_new, 'EXECUTE') then
      raise exception 'replacement_not_available:%', v_new_signature;
    end if;
    v_old := to_regprocedure(v_old_signature);
    if v_old is null then continue; end if;
    select proname into v_name from pg_catalog.pg_proc where oid = v_old;
    if exists (
      select 1 from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid = p.pronamespace
      where p.oid <> v_old and n.nspname not in ('pg_catalog','information_schema')
        and strpos(lower(p.prosrc), v_name) > 0
    ) then
      raise exception 'legacy_read_still_called:%', v_old_signature;
    end if;
  end loop;
end;
$audit$;

drop function if exists public.get_home_recommendations(text,text,integer) restrict;
drop function if exists public.get_my_sent_calendar_share_events(uuid) restrict;
notify pgrst, 'reload schema';
commit;
