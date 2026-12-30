begin;

-- The public entry point still requires source acquisition approval and
-- builds pending facts-only drafts. Extend only the private writer's older
-- host restriction; keep its deduplication, accounting and authorization.
do $migration$
declare
  writer regprocedure := 'life_pilot_launch_private.life_pilot_import_public_events(text,jsonb)'::regprocedure;
  old_guard constant text := 'if v_source is null or v_source !~*';
  definition text := pg_get_functiondef(writer);
  new_guard constant text :=
    'if v_source is null or v_source <> ''https://media.taiwan.net.tw/XMLReleaseAll_public/v2.0/Zh_tw/Event-json.zip'' and v_source !~*';
begin
  -- Fail closed on drift rather than silently shipping against a different
  -- private writer or touching more than one conditional.
  if (length(definition) - length(replace(definition, old_guard, ''))) <> length(old_guard) then
    raise exception 'Unexpected legacy import source guard';
  end if;
  execute replace(definition, old_guard, new_guard);
end;
$migration$;

-- No source is enabled by installing this migration.
notify pgrst, 'reload schema';
commit;
