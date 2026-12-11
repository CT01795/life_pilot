begin;

create function public.get_my_dashboard_ledger_preview(
  p_kind text, p_account_id uuid, p_day_start timestamptz, p_day_end timestamptz
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_email text := public.life_pilot_user_email();
  v_records jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_kind is null or p_kind not in ('accounting', 'points')
     or p_account_id is null or p_day_start is null or p_day_end is null
     or p_day_end <= p_day_start then
    raise exception 'invalid_dashboard_ledger_request' using errcode = '22023';
  end if;

  if p_kind = 'accounting' then
    select jsonb_agg(to_jsonb(preview) order by preview.date desc, preview.id desc)
    into v_records
    from (
      select d.id, d.description, d.value, d.currency, d.created_at, d.date, d."group"
      from public.accounting_account a
      join public.accounting_detail d on d.account_id = a.id
      where a.id = p_account_id and a.is_valid is true
        and lower(trim(a.created_by)) = v_email
        and d.currency = a.main_currency
        and d.date >= p_day_start and d.date < p_day_end
      order by d.date desc, d.id desc limit 5
    ) preview;
  else
    select jsonb_agg(to_jsonb(preview) order by preview.date desc, preview.id desc)
    into v_records
    from (
      select d.id, d.description, d.type, d.value, d.created_at, d.date, d."group"
      from public.point_record_account a
      join public.point_record_detail d on d.account_id = a.id
      where a.id = p_account_id and a.is_valid is true
        and lower(trim(a.created_by)) = v_email
        and d.date >= p_day_start and d.date < p_day_end
      order by d.date desc, d.id desc limit 5
    ) preview;
  end if;
  return coalesce(v_records, '[]'::jsonb);
end;
$$;

revoke all on function public.get_my_dashboard_ledger_preview(
  text, uuid, timestamptz, timestamptz
) from public, anon;
grant execute on function public.get_my_dashboard_ledger_preview(
  text, uuid, timestamptz, timestamptz
) to authenticated, service_role;
notify pgrst, 'reload schema';
commit;
