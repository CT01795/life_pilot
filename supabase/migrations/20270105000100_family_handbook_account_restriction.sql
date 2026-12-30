begin;

-- Use the verified session and the current auth row. A stale email/role claim
-- or another administrator account must not grant access to this feature.
create function public.can_access_private_family_handbook()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(lower(btrim(auth.jwt()->>'email')) = 'minavi@alumni.nccu.edu.tw'
    and auth.jwt()->'app_metadata'->>'role' = 'admin'
    and exists (
      select 1 from auth.users u where u.id = auth.uid()
        and lower(btrim(u.email)) = 'minavi@alumni.nccu.edu.tw'
        and u.raw_app_meta_data->>'role' = 'admin'
    ), false);
$$;
revoke all on function public.can_access_private_family_handbook()
  from public, anon, authenticated;
grant execute on function public.can_access_private_family_handbook() to authenticated;

alter policy family_handbook_own_vault on public.family_handbook_vaults
  using (owner_id = (select auth.uid()) and (select public.can_access_private_family_handbook()));
alter policy family_handbook_own_entries on public.family_handbook_entries
  using (owner_id = (select auth.uid()) and (select public.can_access_private_family_handbook()));

-- All existing backup gates call this check; keep their request, device,
-- expiry and consumption rules intact.
create or replace function public.family_handbook_has_current_admin_role(p_actor uuid)
returns boolean language sql stable set search_path = '' as $$
  select coalesce(p_actor = auth.uid(), false) and public.can_access_private_family_handbook();
$$;

create or replace function public.replace_my_family_handbook_snapshot(p_expected text, p_snapshot jsonb)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_changed integer;
begin
  if not public.can_access_private_family_handbook() then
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

create or replace function public.mutate_my_family_handbook_entry(
  p_vault text, p_id text, p_expected text, p_entry jsonb
)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_vault text;
  v_expected text;
begin
  if not public.can_access_private_family_handbook() then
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

create or replace function public.remove_my_family_handbook_after_move(
  p_vault text, p_version text
)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_changed integer;
begin
  if not public.can_access_private_family_handbook() then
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

-- The only eligible handbook reviewer can approve their own request.
-- Unrelated administrators are not reviewers and cannot block this path.
create or replace function public.list_family_handbook_recovery_requests()
returns table (id uuid, owner_id uuid, vault_id uuid, device_fingerprint text,
               requested_at timestamptz, reviewed_at timestamptz, status text,
               self_approved boolean, can_review boolean)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_actor uuid := auth.uid();
begin
  if not public.family_handbook_has_current_admin_role(v_actor) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  return query select r.id, r.owner_id, r.vault_id, r.device_fingerprint,
    r.requested_at, r.reviewed_at,
    case when r.approved is false then 'declined'
         when coalesce(r.reviewed_at, r.requested_at) <= now() - interval '24 hours' then 'expired'
         when r.approved is true then 'approved'
         else 'pending' end,
    r.self_approved,
    r.reviewed_at is null and r.requested_at > now() - interval '24 hours'
  from public.family_handbook_recovery_requests r
  where r.owner_id = v_actor
  order by r.requested_at desc limit 100;
end;
$$;

create or replace function public.review_family_handbook_recovery(p_request uuid, p_approve boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare v_reviewer uuid := auth.uid();
begin
  if not public.family_handbook_has_current_admin_role(v_reviewer) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  if p_approve is null then raise exception 'invalid_recovery_review' using errcode = '22023'; end if;
  update public.family_handbook_recovery_requests r
  set reviewed_by = v_reviewer, reviewed_at = now(), approved = true,
      self_approved = true
  where r.id = p_request and r.owner_id = v_reviewer and p_approve
    and r.reviewed_at is null and r.requested_at > now() - interval '24 hours';
  if not found then raise exception 'recovery_review_unavailable' using errcode = '42501'; end if;
end;
$$;

notify pgrst, 'reload schema';
commit;
