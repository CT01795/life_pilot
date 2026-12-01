begin;
set local lock_timeout = '5s';

-- Run only after the selected-date stock backends and clients are deployed.
-- The old function's definition and grants are kept in 20261130001100.
do $audit$
declare
  old_rpc regprocedure := to_regprocedure('public.has_stock_prediction_for_day(date)');
  futures_rpc regprocedure := to_regprocedure('public.get_stock_futures_comparison(date,integer)');
  predictions regclass := to_regclass('public.stock_predicted');
  tokens text[] := array['%has_stock_prediction_for_day%', '%stock_prediction_for_day%', '%has_stock_prediction%', '%prediction_for_day%'];
  cron_reference boolean;
begin
  if old_rpc is null then return; end if;
  if futures_rpc is null
     or not has_function_privilege('authenticated', futures_rpc, 'execute')
     or predictions is null
     or not has_column_privilege('authenticated', predictions, 'date', 'select')
     or not has_column_privilege('authenticated', predictions, 'data', 'select') then
    raise exception 'current_stock_reads_not_available';
  end if;
  if exists (
    select 1 from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where p.oid <> old_rpc
      and n.nspname not in ('pg_catalog', 'information_schema')
      and p.prosrc ilike any(tokens)
  ) then
    raise exception 'stock_prediction_presence_rpc_still_referenced';
  end if;
  if to_regclass('cron.job') is not null then
    execute 'select exists(select 1 from cron.job where command ilike any($1))'
      into cron_reference using tokens;
    if cron_reference then
      raise exception 'stock_prediction_presence_rpc_still_scheduled';
    end if;
  end if;
end;
$audit$;

drop function if exists public.has_stock_prediction_for_day(date) restrict;
notify pgrst, 'reload schema';
commit;
