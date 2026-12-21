begin;

-- Review only. No record, backup, password, or device key belongs in this table.
-- Approval never opens a vault or changes the owner's password.
create table public.family_handbook_recovery_requests (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  vault_id uuid not null,
  device_fingerprint text not null check (device_fingerprint ~ '^[0-9a-f]{64}$'),
  requested_at timestamptz not null default now(),
  reviewed_by uuid references auth.users(id) on delete cascade,
  reviewed_at timestamptz,
  approved boolean,
  self_approved boolean not null default false,
  check (self_approved = (coalesce(reviewed_by = owner_id, false) and approved is true)),
  check (reviewed_by is distinct from owner_id or self_approved),
  check ((reviewed_by is null and reviewed_at is null and approved is null) or
         (reviewed_by is not null and reviewed_at is not null and approved is not null))
);

create index family_handbook_recovery_owner_requested_idx
  on public.family_handbook_recovery_requests(owner_id, requested_at desc);
create index family_handbook_recovery_pending_requested_idx
  on public.family_handbook_recovery_requests(requested_at desc)
  where reviewed_at is null;

alter table public.family_handbook_recovery_requests enable row level security;
revoke all on public.family_handbook_recovery_requests from public, anon, authenticated;

-- JWT privileges can outlive a role change. Recheck the database role on
-- each operation, and count all other administrator accounts conservatively.
create function public.family_handbook_has_current_admin_role(p_actor uuid)
returns boolean language sql stable set search_path = '' as $$
  select (auth.jwt()->'app_metadata'->>'role') is not distinct from 'admin'
    and exists (
      select 1 from auth.users u where u.id = p_actor
        and u.raw_app_meta_data->>'role' = 'admin'
    );
$$;
revoke all on function public.family_handbook_has_current_admin_role(uuid)
  from public, anon, authenticated;

create function public.request_family_handbook_recovery(
  p_vault uuid, p_device_fingerprint text
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_id uuid;
begin
  if not public.family_handbook_has_current_admin_role(v_owner) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  if p_vault is null or p_device_fingerprint is null or
     p_device_fingerprint !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid_recovery_request' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('family-handbook-recovery:' || v_owner::text, 0));
  select r.id into v_id
  from public.family_handbook_recovery_requests r
  where r.owner_id = v_owner and r.vault_id = p_vault
    and r.device_fingerprint = p_device_fingerprint and r.reviewed_at is null
    and r.requested_at > now() - interval '24 hours'
  order by r.requested_at desc limit 1;
  if v_id is not null then return v_id; end if;
  if (select count(*) from public.family_handbook_recovery_requests r
      where r.owner_id = v_owner and r.requested_at > now() - interval '24 hours') >= 5 then
    raise exception 'recovery_request_limit_reached' using errcode = '54000';
  end if;
  insert into public.family_handbook_recovery_requests(owner_id, vault_id, device_fingerprint)
    values (v_owner, p_vault, p_device_fingerprint) returning id into v_id;
  return v_id;
end;
$$;

create function public.list_family_handbook_recovery_requests()
returns table (id uuid, owner_id uuid, vault_id uuid, device_fingerprint text,
               requested_at timestamptz, reviewed_at timestamptz, status text,
               self_approved boolean, can_review boolean)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_actor uuid := auth.uid();
  v_sole_admin boolean;
begin
  if not public.family_handbook_has_current_admin_role(v_actor) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  v_sole_admin := not exists (
    select 1 from auth.users u where u.id <> v_actor and u.raw_app_meta_data->>'role' = 'admin'
  );
  return query select r.id, r.owner_id, r.vault_id, r.device_fingerprint,
    r.requested_at, r.reviewed_at,
    case when r.approved is false then 'declined'
         when coalesce(r.reviewed_at, r.requested_at) <= now() - interval '24 hours' then 'expired'
         when r.approved is true then 'approved'
         else 'pending' end,
    r.self_approved,
    r.reviewed_at is null and r.requested_at > now() - interval '24 hours'
      and (r.owner_id <> v_actor or v_sole_admin)
  from public.family_handbook_recovery_requests r
  where r.owner_id = v_actor or
        (r.reviewed_at is null and r.requested_at > now() - interval '24 hours')
  order by r.requested_at desc limit 100;
end;
$$;

create function public.review_family_handbook_recovery(p_request uuid, p_approve boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare v_reviewer uuid := auth.uid();
begin
  if not public.family_handbook_has_current_admin_role(v_reviewer) then
    raise exception 'family_handbook_admin_required' using errcode = '42501';
  end if;
  if p_approve is null then raise exception 'invalid_recovery_review' using errcode = '22023'; end if;
  update public.family_handbook_recovery_requests r
  set reviewed_by = v_reviewer, reviewed_at = now(), approved = p_approve,
      self_approved = (r.owner_id = v_reviewer)
  where r.id = p_request and r.reviewed_at is null
    and r.requested_at > now() - interval '24 hours'
    and (r.owner_id <> v_reviewer or (
      p_approve and not exists (
        select 1 from auth.users u where u.id <> v_reviewer
          and u.raw_app_meta_data->>'role' = 'admin'
      )
    ));
  if not found then raise exception 'recovery_review_unavailable' using errcode = '42501'; end if;
end;
$$;

revoke all on function public.request_family_handbook_recovery(uuid, text),
  public.list_family_handbook_recovery_requests(),
  public.review_family_handbook_recovery(uuid, boolean) from public, anon, authenticated;
grant execute on function public.request_family_handbook_recovery(uuid, text),
  public.list_family_handbook_recovery_requests(),
  public.review_family_handbook_recovery(uuid, boolean) to authenticated;

commit;
