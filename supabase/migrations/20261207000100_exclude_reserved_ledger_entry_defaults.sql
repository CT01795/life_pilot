begin;

create or replace function public.get_my_ledger_entry_defaults(
  p_expected_email text,
  p_accounting_account_id uuid default null,
  p_point_account_id uuid default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_email text := public.life_pilot_user_email();
  v_accounting jsonb;
  v_points jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if v_email <> lower(trim(coalesce(p_expected_email, ''))) then
    raise exception 'account_changed' using errcode = '42501';
  end if;

  if p_accounting_account_id is not null then
    select jsonb_build_object(
      'value', detail.value,
      'primary_category', detail.primary_category
    )
    into v_accounting
    from public.accounting_detail detail
    join public.accounting_account account_row
      on account_row.id = detail.account_id
    where detail.account_id = p_accounting_account_id
      and detail.type ilike 'balance'
      and lower(trim(coalesce(detail.primary_category, ''))) <> 'reserved'
      and account_row.is_valid is true
      and lower(trim(account_row.created_by)) = v_email
    order by detail.date desc, detail.id desc
    limit 1;
  end if;

  if p_point_account_id is not null then
    select jsonb_build_object(
      'value', detail.value,
      'primary_category', detail.primary_category
    )
    into v_points
    from public.point_record_detail detail
    join public.point_record_account account_row
      on account_row.id = detail.account_id
    where detail.account_id = p_point_account_id
      and detail.type ilike 'points'
      and lower(trim(coalesce(detail.primary_category, ''))) <> 'reserved'
      and account_row.is_valid is true
      and lower(trim(account_row.created_by)) = v_email
    order by detail.date desc, detail.id desc
    limit 1;
  end if;

  return jsonb_build_object('accounting', v_accounting, 'points', v_points);
end;
$$;

notify pgrst, 'reload schema';
commit;
