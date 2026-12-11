begin;

create function public.remove_my_family_handbook_after_move(
  p_vault text, p_version text
)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_changed integer;
begin
  if v_owner is null or (auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  delete from public.family_handbook_vaults
    where owner_id = v_owner
      and envelope->>'vault' = p_vault
      and envelope->>'version' = p_version;
  get diagnostics v_changed = row_count;
  return v_changed = 1;
end;
$$;

revoke all on function public.remove_my_family_handbook_after_move(text,text) from public, anon;
grant execute on function public.remove_my_family_handbook_after_move(text,text) to authenticated;
notify pgrst, 'reload schema';
commit;
