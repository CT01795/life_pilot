begin;

create table public.family_handbook_vaults (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  envelope jsonb not null check (
    jsonb_typeof(envelope) = 'object' and envelope ?& array['vault','version','salt','proof']
  )
);
create table public.family_handbook_entries (
  owner_id uuid not null references public.family_handbook_vaults(owner_id) on delete cascade,
  entry_id text not null,
  envelope jsonb not null check (
    jsonb_typeof(envelope) = 'object'
    and envelope ?& array['id','version','index','body']
    and envelope->>'id' = entry_id
  ),
  primary key (owner_id, entry_id)
);
alter table public.family_handbook_vaults enable row level security;
alter table public.family_handbook_entries enable row level security;
revoke all on public.family_handbook_vaults, public.family_handbook_entries
  from public, anon, authenticated;
grant select on public.family_handbook_vaults, public.family_handbook_entries
  to authenticated;
create policy family_handbook_own_vault on public.family_handbook_vaults
  for select to authenticated using (
    owner_id = (select auth.uid())
    and (select auth.jwt()->'app_metadata'->>'role') = 'admin'
  );
create policy family_handbook_own_entries on public.family_handbook_entries
  for select to authenticated using (
    owner_id = (select auth.uid())
    and (select auth.jwt()->'app_metadata'->>'role') = 'admin'
  );

create function public.read_my_family_handbook_snapshot()
returns jsonb language sql stable security invoker set search_path = '' as $$
  select jsonb_build_object('header', v.envelope, 'entries', coalesce(
    (select jsonb_agg(e.envelope order by e.entry_id)
     from public.family_handbook_entries e where e.owner_id = v.owner_id),
    '[]'::jsonb))
  from public.family_handbook_vaults v where v.owner_id = auth.uid()
$$;

create function public.replace_my_family_handbook_snapshot(p_expected text, p_snapshot jsonb)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_changed integer;
begin
  if v_owner is null or (auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  if p_expected is null then
    insert into public.family_handbook_vaults(owner_id, envelope)
    values (v_owner, p_snapshot->'header') on conflict (owner_id) do nothing;
  else
    update public.family_handbook_vaults
    set envelope = p_snapshot->'header'
    where owner_id = v_owner and envelope->>'version' = p_expected;
  end if;
  get diagnostics v_changed = row_count;
  if v_changed <> 1 then return false; end if;
  delete from public.family_handbook_entries where owner_id = v_owner;
  insert into public.family_handbook_entries(owner_id, entry_id, envelope)
    select v_owner, element->>'id', element
    from jsonb_array_elements(p_snapshot->'entries') as e(element);
  return true;
end;
$$;

create function public.mutate_my_family_handbook_entry(
  p_vault text, p_id text, p_expected text, p_entry jsonb
)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_vault text;
  v_expected text;
begin
  if v_owner is null or (auth.jwt()->'app_metadata'->>'role') is distinct from 'admin' then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  select envelope->>'vault' into v_vault from public.family_handbook_vaults
    where owner_id = v_owner for update;
  if not found or p_vault is distinct from v_vault then return false; end if;
  select envelope->>'version' into v_expected from public.family_handbook_entries
    where owner_id = v_owner and entry_id = p_id;
  if p_expected is distinct from v_expected then return false; end if;
  if p_entry is null then
    delete from public.family_handbook_entries where owner_id = v_owner and entry_id = p_id;
  else
    insert into public.family_handbook_entries(owner_id, entry_id, envelope)
      values (v_owner, p_id, p_entry)
      on conflict (owner_id, entry_id) do update set envelope = excluded.envelope;
  end if;
  update public.family_handbook_vaults
    set envelope = jsonb_set(envelope, '{version}', to_jsonb(gen_random_uuid()::text))
    where owner_id = v_owner;
  return true;
end;
$$;

revoke all on function public.read_my_family_handbook_snapshot() from public, anon;
revoke all on function public.replace_my_family_handbook_snapshot(text,jsonb) from public, anon;
revoke all on function public.mutate_my_family_handbook_entry(text,text,text,jsonb) from public, anon;
grant execute on function public.read_my_family_handbook_snapshot() to authenticated;
grant execute on function public.replace_my_family_handbook_snapshot(text,jsonb) to authenticated;
grant execute on function public.mutate_my_family_handbook_entry(text,text,text,jsonb) to authenticated;
notify pgrst, 'reload schema';
commit;
