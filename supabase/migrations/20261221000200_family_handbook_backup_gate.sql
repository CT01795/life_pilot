begin;

-- The gate is an independent random factor, not a vault key or a backup.
-- Without the enrolled Android private key it cannot decrypt the local file.
create table public.family_handbook_backup_gates (
  id uuid primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  vault_id uuid not null,
  device_fingerprint text not null check (device_fingerprint ~ '^[0-9a-f]{64}$'),
  factor text not null default (gen_random_uuid()::text || gen_random_uuid()::text),
  sealed_digest text check (sealed_digest ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now(),
  consumed_at timestamptz
);
alter table public.family_handbook_backup_gates enable row level security;
revoke all on public.family_handbook_backup_gates from public, anon, authenticated;
create index family_handbook_backup_gate_owner_idx
  on public.family_handbook_backup_gates(owner_id, created_at desc);
alter table public.family_handbook_recovery_requests
  add column backup_id uuid references public.family_handbook_backup_gates(id) on delete cascade;
create unique index family_handbook_backup_request_idx
  on public.family_handbook_recovery_requests(backup_id) where reviewed_at is null;

create function public.register_family_handbook_backup(
  p_backup uuid, p_vault uuid, p_device_fingerprint text
) returns text language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := auth.uid();
  v_factor text;
begin
  if not public.family_handbook_has_current_admin_role(v_actor) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('family-backup:' || v_actor::text, 0));
  if (select count(*) from public.family_handbook_backup_gates
      where owner_id = v_actor and created_at > now() - interval '1 day') >= 10 then
    raise exception 'backup_limit_reached' using errcode = '54000';
  end if;
  insert into public.family_handbook_backup_gates(id, owner_id, vault_id, device_fingerprint)
    values (p_backup, v_actor, p_vault, p_device_fingerprint) returning factor into v_factor;
  return v_factor;
end;
$$;

create function public.seal_family_handbook_backup(p_backup uuid, p_digest text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.family_handbook_has_current_admin_role(auth.uid()) or
      p_digest is null or p_digest !~ '^[0-9a-f]{64}$' then
    raise exception 'backup_unavailable' using errcode = '42501';
  end if;
  update public.family_handbook_backup_gates set sealed_digest = p_digest
    where id = p_backup and owner_id = auth.uid() and consumed_at is null
      and (sealed_digest is null or sealed_digest = p_digest);
  if not found then raise exception 'backup_unavailable' using errcode = '42501'; end if;
end;
$$;

create function public.verify_family_handbook_backup(
  p_backup uuid, p_fingerprint text, p_digest text
) returns boolean language sql stable security definer set search_path = '' as $$
  select public.family_handbook_has_current_admin_role(auth.uid()) and exists (
    select 1 from public.family_handbook_backup_gates
    where id = p_backup and owner_id = auth.uid() and device_fingerprint = p_fingerprint
      and sealed_digest = p_digest and consumed_at is null
  );
$$;

create function public.request_family_handbook_backup(p_backup uuid, p_fingerprint text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := auth.uid();
  v_gate public.family_handbook_backup_gates%rowtype;
  v_id uuid;
begin
  if not public.family_handbook_has_current_admin_role(v_actor) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('family-handbook-recovery:' || v_actor::text, 0));
  select * into v_gate from public.family_handbook_backup_gates
    where id = p_backup and owner_id = v_actor and device_fingerprint = p_fingerprint
      and sealed_digest is not null and consumed_at is null;
  if not found then raise exception 'backup_unavailable' using errcode = '42501'; end if;
  select r.id into v_id from public.family_handbook_recovery_requests r
    where r.backup_id = p_backup
      and coalesce(r.reviewed_at, r.requested_at) > now() - interval '24 hours'
      and r.approved is distinct from false
    order by r.requested_at desc limit 1;
  if found then return v_id; end if;
  if (select count(*) from public.family_handbook_recovery_requests
      where owner_id = v_actor and requested_at > now() - interval '24 hours') >= 5 then
    raise exception 'recovery_request_limit_reached' using errcode = '54000';
  end if;
  delete from public.family_handbook_recovery_requests
    where backup_id = p_backup and reviewed_at is null
      and requested_at <= now() - interval '24 hours';
  insert into public.family_handbook_recovery_requests(owner_id, vault_id, device_fingerprint, backup_id)
    values (v_actor, v_gate.vault_id, p_fingerprint, p_backup) returning id into v_id;
  return v_id;
end;
$$;

create function public.release_family_handbook_backup(
  p_request uuid, p_backup uuid, p_fingerprint text
) returns text language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := auth.uid();
  v_factor text;
begin
  if not public.family_handbook_has_current_admin_role(v_actor) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  select g.factor into v_factor
  from public.family_handbook_backup_gates g
  join public.family_handbook_recovery_requests r on r.backup_id = g.id
  where r.id = p_request and g.id = p_backup
    and g.owner_id = v_actor and r.owner_id = v_actor
    and g.device_fingerprint = p_fingerprint and r.device_fingerprint = p_fingerprint
    and r.approved is true and r.reviewed_at > now() - interval '24 hours'
    and g.sealed_digest is not null and g.consumed_at is null;
  return v_factor;
end;
$$;

-- A release is repeatable within the approved window so a cancelled device
-- prompt/lost connection doesn't strand the owner. Close it after confirmed save.
create function public.complete_family_handbook_backup(p_backup uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.family_handbook_has_current_admin_role(auth.uid()) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  update public.family_handbook_backup_gates g set consumed_at = now(), factor = ''
    where g.owner_id = auth.uid() and g.consumed_at is null and exists (
      select 1 from public.family_handbook_backup_gates used
      where used.id = p_backup and used.owner_id = g.owner_id and used.vault_id = g.vault_id
        and used.consumed_at is null
    );
end;
$$;

revoke execute on function public.request_family_handbook_recovery(uuid, text) from authenticated;
revoke all on function public.register_family_handbook_backup(uuid, uuid, text),
  public.seal_family_handbook_backup(uuid, text),
  public.verify_family_handbook_backup(uuid, text, text),
  public.request_family_handbook_backup(uuid, text),
  public.release_family_handbook_backup(uuid, uuid, text),
  public.complete_family_handbook_backup(uuid) from public, anon, authenticated;
grant execute on function public.register_family_handbook_backup(uuid, uuid, text),
  public.seal_family_handbook_backup(uuid, text),
  public.verify_family_handbook_backup(uuid, text, text),
  public.request_family_handbook_backup(uuid, text),
  public.release_family_handbook_backup(uuid, uuid, text),
  public.complete_family_handbook_backup(uuid) to authenticated;

commit;
