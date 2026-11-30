begin;

-- Adjust only the obsolete local-price restriction in the deployed save RPC.
-- Keep its admin check, vendor rules, quota validation, billing cycle and
-- existing create/update routines (including their table protections).
do $migration$
declare
  v_rpc regprocedure := to_regprocedure('public.admin_save_pricing_version(boolean,jsonb,uuid)');
  v_definition text;
  v_before constant text := $clause$if v_storage is null or v_storage not in ('cloud','local') or (v_storage='local' and v_price=0) then raise exception 'invalid_storage_plan'; end if;$clause$;
  v_after constant text := $clause$if v_storage is null or v_storage not in ('cloud','local') then raise exception 'invalid_storage_plan'; end if;$clause$;
begin
  if v_rpc is null then
    raise exception 'admin_save_pricing_version_missing';
  end if;
  v_definition := pg_get_functiondef(v_rpc);
  if strpos(v_definition, v_before) = 0 then
    if strpos(v_definition, v_after) > 0 then
      return;
    end if;
    raise exception 'admin_save_pricing_version_definition_changed';
  end if;
  if length(v_definition) - length(replace(v_definition, v_before, '')) <> length(v_before) then
    raise exception 'admin_save_pricing_version_ambiguous_storage_validation';
  end if;
  execute replace(v_definition, v_before, v_after);
end;
$migration$;

notify pgrst, 'reload schema';
commit;
