begin;

create or replace function public.get_my_ledger_explorer_page_v3(
  p_kind text, p_account_id uuid, p_type text, p_keyword text,
  p_category text, p_category_keys text[], p_currency text,
  p_offset integer, p_limit integer, p_positive boolean,
  p_from_inclusive timestamptz, p_before_exclusive timestamptz
)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_account text;
  v_detail text;
  v_total text;
  v_currency text;
  v_email text := public.life_pilot_user_email();
  v_account_total numeric;
  v_result jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_account_id is null or p_type is distinct from
      (case p_kind when 'accounting' then 'balance' when 'points' then 'points' end)
      or p_offset is null or p_offset < 0 or p_limit is null or p_limit not between 1 and 80
      or (p_from_inclusive is not null and p_before_exclusive is not null
          and p_from_inclusive >= p_before_exclusive)
      or length(coalesce(p_keyword, '')) > 512
      or cardinality(coalesce(p_category_keys, array[]::text[])) > 128 then
    raise exception 'invalid_ledger_explorer_query' using errcode = '22023';
  end if;
  case p_kind
    when 'accounting' then
      v_account := 'accounting_account'; v_detail := 'accounting_detail';
      v_total := 'balance'; v_currency := 'd.currency::text';
    when 'points' then
      v_account := 'point_record_account'; v_detail := 'point_record_detail';
      v_total := 'points'; v_currency := 'null::text';
    else raise exception 'invalid_ledger_kind' using errcode = '22023';
  end case;

  execute format(
    'select coalesce(a.%I, 0) from public.%I a where a.id = $1 and a.is_valid is true and lower(trim(a.created_by)) = $2',
    v_total, v_account
  ) into v_account_total using p_account_id, v_email;
  if v_account_total is null then
    raise exception 'ledger_account_not_available' using errcode = '42501';
  end if;

  execute format($query$
    with matches as not materialized (
      select d.id, d.account_id, d.created_at, d.date,
        coalesce(nullif(d.primary_category, ''), 'uncategorized') as primary_category,
        d."group", d.description, d.type, d.value, %2$s as currency
      from public.%1$I d
      where d.account_id = $1 and lower(d.type) = $2
        and ($11 is null or d.date >= $11)
        and ($12 is null or d.date < $12)
        and ($10 is null or ($10 and d.value > 0) or (not $10 and d.value < 0))
        and ($4 is null or coalesce(nullif(d.primary_category, ''), 'uncategorized') = $4)
        and ($3 = '' or strpos(lower(coalesce(d.description, '')), $3) > 0
          or strpos(lower(coalesce(d."group", '')), $3) > 0
          or strpos(lower(coalesce(nullif(d.primary_category, ''), 'uncategorized')), $3) > 0
          or coalesce(nullif(d.primary_category, ''), 'uncategorized') = any($5))
    ), page as materialized (
      select * from matches
      order by (primary_category = 'reserved') desc, date desc nulls last, id desc
      offset $7 limit ($8 + 1)
    )
    select jsonb_build_object(
      'rows', coalesce((
        select jsonb_agg(to_jsonb(r) order by (r.primary_category = 'reserved') desc, r.date desc nulls last, r.id desc)
        from (select * from page order by (primary_category = 'reserved') desc,
              date desc nulls last, id desc limit $8) r
      ), '[]'::jsonb),
      'next_offset', case when (select count(*) from page) > $8 then $7::bigint + $8 end
    ) || case when $7 = 0 then (
      select jsonb_build_object(
        'positive', coalesce(sum(value) filter (where value > 0), 0),
        'negative', coalesce(sum(value) filter (where value < 0), 0),
        'account_total', $9,
        'latest', (
          select jsonb_build_object(
            'value', d.value, 'primary_category', d.primary_category,
            'group', d."group", 'currency', %2$s
          )
          from public.%1$I d
          where d.account_id = $1 and lower(d.type) = $2
            and d.primary_category is distinct from 'reserved'
          order by d.date desc nulls last, d.id desc
          limit 1
        )
      )
      from matches
      where $6 is null or currency = $6
    ) else '{}'::jsonb end
  $query$, v_detail, v_currency) into v_result
  using p_account_id, p_type, lower(trim(coalesce(p_keyword, ''))),
        p_category, coalesce(p_category_keys, array[]::text[]),
        case when p_kind = 'accounting' then nullif(p_currency, '') else null end,
        p_offset, p_limit, v_account_total, p_positive, p_from_inclusive, p_before_exclusive;
  return v_result;
end;
$$;

revoke all on function public.get_my_ledger_explorer_page_v3(text, uuid, text, text, text, text[], text, integer, integer, boolean, timestamptz, timestamptz) from public, anon;
grant execute on function public.get_my_ledger_explorer_page_v3(text, uuid, text, text, text, text[], text, integer, integer, boolean, timestamptz, timestamptz) to authenticated;
notify pgrst, 'reload schema';
commit;
