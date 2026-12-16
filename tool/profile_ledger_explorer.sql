-- Run with psql on an approved PostgreSQL connection, using a representative
-- account that the test user owns (or a synthetic fixture):
--   psql -X -v kind=points -v account_id=<uuid> -f tool/profile_ledger_explorer.sql
-- Optional -v keyword=... -v category=... -v currency=... -v positive=true|false
--          -v category_keys='{food,travel}' . Use non-sensitive test keywords.
-- For RLS fidelity use an authenticated test-user session. Do not compare a
-- privileged diagnostic connection with app-role timings as if they were equal.
\set ON_ERROR_STOP on
\if :{?kind}
\else
  \set kind points
\endif
\if :{?account_id}
\else
  \echo Supply -v account_id=<uuid>
  \quit
\endif
\if :{?keyword}
\else
  \set keyword ''
\endif
\if :{?category}
\else
  \set category ''
\endif
\if :{?currency}
\else
  \set currency ''
\endif
\if :{?positive}
\else
  \set positive ''
\endif
\if :{?category_keys}
\else
  \set category_keys '{}'
\endif

begin read only;
set local statement_timeout = '15s';
set local lock_timeout = '2s';

-- Mirror get_my_ledger_explorer_page_v2 with the same normalized filters
-- and 40 displayed rows plus one continuation probe. The aggregate does
-- not reference the page limit. Unfiltered defaults deliberately skip
-- reserved rows and do not inherit the current search or currency.
with args as (
  select case :'kind' when 'accounting' then 'accounting_detail'
                      when 'points' then 'point_record_detail' end as detail,
         case :'kind' when 'accounting' then 'balance' when 'points' then 'points' end as detail_type,
         case when :'kind' = 'accounting' then 'd.currency::text'
              else 'null::text' end as currency_expr,
         case when :'kind' = 'accounting' then nullif(:'currency', '') end as currency_filter,
         nullif(:'positive', '')::boolean as direction,
         nullif(:'category', '') as category,
         lower(trim(:'keyword')) as keyword
), source as (
  select format($sql$
    select d.id, d.account_id, d.created_at, d.date,
      coalesce(nullif(d.primary_category, ''), 'uncategorized') as primary_category,
      d."group", d.description, d.type, d.value, %1$s as currency
    from public.%2$I d
    where d.account_id = %3$L::uuid and lower(d.type) = %4$L
      and (%5$L::boolean is null or (%5$L::boolean and d.value > 0)
           or (not %5$L::boolean and d.value < 0))
      and (%6$L is null or coalesce(nullif(d.primary_category, ''), 'uncategorized') = %6$L)
      and (%7$L = '' or strpos(lower(coalesce(d.description, '')), %7$L) > 0
        or strpos(lower(coalesce(d."group", '')), %7$L) > 0
        or strpos(lower(coalesce(nullif(d.primary_category, ''), 'uncategorized')), %7$L) > 0
        or coalesce(nullif(d.primary_category, ''), 'uncategorized') = any(%8$L::text[]))
  $sql$, currency_expr, detail, :'account_id', detail_type, direction,
         category, keyword, :'category_keys') as matching, args.*
  from args
)
select
  format($sql$
    explain (analyze, buffers, summary)
    with page as materialized (
      select * from (%s) m
      order by (primary_category = 'reserved') desc, date desc nulls last, id desc
      limit 41
    )
    select (select count(*) from page),
      coalesce(jsonb_agg(to_jsonb(r) order by (r.primary_category = 'reserved') desc,
          r.date desc nulls last, r.id desc), '[]'::jsonb)
    from (select * from page order by (primary_category = 'reserved') desc,
      date desc nulls last, id desc limit 40) r
  $sql$, matching) as page_query,
  format($sql$
    explain (analyze, buffers, summary)
    select coalesce(sum(value) filter (where value > 0), 0),
           coalesce(sum(value) filter (where value < 0), 0)
    from (%s) m where %L is null or currency = %L
  $sql$, matching, currency_filter, currency_filter) as totals_query,
  format($sql$
    explain (analyze, buffers, summary)
    select jsonb_build_object('value', d.value, 'primary_category',
      d.primary_category, 'group', d."group", 'currency', %s)
    from public.%I d where d.account_id = %L::uuid and lower(d.type) = %L
      and d.primary_category is distinct from 'reserved'
    order by d.date desc nulls last, d.id desc limit 1
  $sql$, currency_expr, detail, :'account_id', detail_type) as defaults_query
from source
\gset

\echo === First page ===
select :'page_query' \gexec
\echo === All matching rows subtotal ===
select :'totals_query' \gexec
\echo === Latest non-reserved default ===
select :'defaults_query' \gexec

rollback;
