begin;

create or replace function public.update_my_ledger_account_identity(
  p_kind text, p_account_id uuid, p_name text, p_category text
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := public.life_pilot_user_email();
  v_name text := trim(p_name);
  v_category text := trim(p_category);
begin
  if auth.uid() is null or nullif(v_email, '') is null or not exists (
    select 1 from auth.users u where u.id = auth.uid()
      and (u.banned_until is null or u.banned_until <= now())
  ) then
    raise exception 'ledger_account_unavailable' using errcode = '42501';
  end if;
  if public.life_pilot_cloud_writes_allowed() is distinct from true then
    raise exception 'LIFE_PILOT_RENEWAL_REQUIRED' using errcode = 'P0001';
  end if;
  if p_kind is null or p_kind not in ('accounting', 'points')
    or p_account_id is null or nullif(v_name, '') is null
    or v_category is null or v_category not in ('personal', 'project') then
    raise exception 'invalid_ledger_account' using errcode = '22023';
  end if;

  -- Same target lock used by account creation/restoration. An inactive
  -- name also stays reserved so renaming never reassigns its history.
  perform pg_advisory_xact_lock(hashtextextended(
    concat_ws('|', v_email, p_kind, v_category, v_name), 0
  ));
  if p_kind = 'accounting' then
    perform 1 from public.accounting_account a
    where a.id = p_account_id and lower(trim(a.created_by)) = v_email
      and a.is_valid is true
    for update;
    if not found then
      raise exception 'ledger_account_unavailable' using errcode = '42501';
    end if;
    if exists (
      select 1 from public.accounting_account a
      where lower(trim(a.created_by)) = v_email and a.id <> p_account_id
        and a.account = v_name and a.category = v_category
    ) then
      raise exception 'account_already_exists' using errcode = '23505';
    end if;
    update public.accounting_account a set account = v_name, category = v_category
    where a.id = p_account_id;
    update public.accounting_balance_by_currency b set category = v_category
    where b.account_id = p_account_id and b.category is distinct from v_category;
  else
    perform 1 from public.point_record_account a
    where a.id = p_account_id and lower(trim(a.created_by)) = v_email
      and a.is_valid is true
    for update;
    if not found then
      raise exception 'ledger_account_unavailable' using errcode = '42501';
    end if;
    if exists (
      select 1 from public.point_record_account a
      where lower(trim(a.created_by)) = v_email and a.id <> p_account_id
        and a.account = v_name and a.category = v_category
    ) then
      raise exception 'account_already_exists' using errcode = '23505';
    end if;
    update public.point_record_account a set account = v_name, category = v_category
    where a.id = p_account_id;
  end if;
end;
$$;

revoke all on function public.update_my_ledger_account_identity(text,uuid,text,text) from public, anon;
grant execute on function public.update_my_ledger_account_identity(text,uuid,text,text) to authenticated;
notify pgrst, 'reload schema';
commit;
