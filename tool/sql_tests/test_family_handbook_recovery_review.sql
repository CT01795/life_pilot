\set ON_ERROR_STOP on
-- Run only on an empty, disposable PostgreSQL instance.
create role anon;
create role authenticated;
create schema auth;
create table auth.users (id uuid primary key, raw_app_meta_data jsonb not null);
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('test.uid', true), '')::uuid
$$;
create function auth.jwt() returns jsonb language sql stable as $$
  select jsonb_build_object('app_metadata', jsonb_build_object('role', current_setting('test.role', true)))
$$;
insert into auth.users values
  ('00000000-0000-0000-0000-000000000001', '{"role":"admin"}'),
  ('00000000-0000-0000-0000-000000000002', '{"role":"admin"}'),
  ('00000000-0000-0000-0000-000000000003', '{"role":"member"}');

\ir ../../supabase/migrations/20261221000100_family_handbook_recovery_review.sql
\ir ../../supabase/migrations/20261221000200_family_handbook_backup_gate.sql

set role authenticated;
select set_config('test.uid', '00000000-0000-0000-0000-000000000001', false);
select set_config('test.role', 'admin', false);
do $$ declare
  v_id uuid;
  v_backup uuid := '00000000-0000-0000-0000-000000000011';
  v_device text := repeat('a', 64);
begin
  perform public.register_family_handbook_backup(v_backup, '00000000-0000-0000-0000-000000000010', v_device);
  perform public.seal_family_handbook_backup(v_backup, repeat('a', 64));
  v_id := public.request_family_handbook_backup(v_backup, v_device);
  if v_id is distinct from public.request_family_handbook_backup(v_backup, v_device) then
    raise exception 'Duplicate request should reuse pending request';
  end if;
  perform set_config('test.request', v_id::text, false);
  if not exists(select from public.list_family_handbook_recovery_requests() r
                where r.id = v_id and not r.can_review) then
    raise exception 'Owner cannot review while another administrator exists';
  end if;
  begin
    perform public.review_family_handbook_recovery(v_id, true);
    raise exception 'Owner must not approve their own recovery';
  exception when insufficient_privilege then null;
  end;
  begin
    perform * from public.family_handbook_recovery_requests;
    raise exception 'Clients must not read internal request table directly';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('test.uid', '00000000-0000-0000-0000-000000000003', false);
select set_config('test.role', 'member', false);
do $$ begin
  begin
    perform * from public.list_family_handbook_recovery_requests();
    raise exception 'Members cannot list administrator requests';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.review_family_handbook_recovery(current_setting('test.request')::uuid, true);
    raise exception 'Members cannot approve requests';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('test.uid', '00000000-0000-0000-0000-000000000002', false);
select set_config('test.role', 'admin', false);
do $$ declare v_id uuid := current_setting('test.request')::uuid; begin
  if not exists(select from public.list_family_handbook_recovery_requests() r where r.id = v_id and r.status = 'pending') then
    raise exception 'Independent administrator must be able to review active request';
  end if;
  perform public.review_family_handbook_recovery(v_id, true);
  begin
    perform public.review_family_handbook_recovery(v_id, false);
    raise exception 'Completed review must not be altered';
  exception when insufficient_privilege then null;
  end;
  if exists(select from public.list_family_handbook_recovery_requests() r where r.id = v_id) then
    raise exception 'Reviewed items disappear from the reviewer queue';
  end if;
end $$;

select set_config('test.uid', '00000000-0000-0000-0000-000000000001', false);
do $$ begin
  if not exists(select from public.list_family_handbook_recovery_requests() r where r.id = current_setting('test.request')::uuid and r.status = 'approved') then
    raise exception 'The owner must see their approval';
  end if;
end $$;

reset role;
update public.family_handbook_recovery_requests set reviewed_at = now() - interval '25 hours';
set role authenticated;
do $$ begin
  if not exists(select from public.list_family_handbook_recovery_requests() r where r.id = current_setting('test.request')::uuid and r.status = 'expired') then
    raise exception 'A stale approval cannot be reported as active';
  end if;
end $$;
reset role;

-- While a second account still has an admin JWT after being demoted,
-- authoritative server roles determine who may review.
update auth.users set raw_app_meta_data = '{"role":"member"}'
where id = '00000000-0000-0000-0000-000000000002';
set role authenticated;
select set_config('test.uid', '00000000-0000-0000-0000-000000000001', false);
select set_config('test.role', 'admin', false);
do $$ declare
  v_id uuid;
  v_backup uuid := '00000000-0000-0000-0000-000000000012';
  v_device text := repeat('b', 64);
begin
  perform public.register_family_handbook_backup(v_backup, '00000000-0000-0000-0000-000000000010', v_device);
  perform public.seal_family_handbook_backup(v_backup, repeat('b', 64));
  v_id := public.request_family_handbook_backup(v_backup, v_device);
  perform set_config('test.sole_request', v_id::text, false);
  if not exists(select from public.list_family_handbook_recovery_requests() r
                where r.id = v_id and r.can_review and not r.self_approved) then
    raise exception 'The sole administrator may approve a pending request';
  end if;
end $$;

select set_config('test.uid', '00000000-0000-0000-0000-000000000002', false);
do $$ begin
  begin
    perform public.review_family_handbook_recovery(current_setting('test.sole_request')::uuid, true);
    raise exception 'A stale admin JWT must not allow approval';
  exception when insufficient_privilege then null;
  end;
end $$;

select set_config('test.uid', '00000000-0000-0000-0000-000000000001', false);
do $$ declare v_id uuid := current_setting('test.sole_request')::uuid; begin
  perform public.review_family_handbook_recovery(v_id, true);
  if not exists(select from public.list_family_handbook_recovery_requests() r
                where r.id = v_id and r.status = 'approved' and r.self_approved and not r.can_review) then
    raise exception 'Self-approval must be recorded and non-repeatable';
  end if;
end $$;
reset role;

do $$ begin
  if has_function_privilege('anon', 'public.request_family_handbook_backup(uuid,text)', 'execute') then
    raise exception 'Anonymous callers must not create requests';
  end if;
end $$;

set role authenticated;
select set_config('test.uid', '00000000-0000-0000-0000-000000000001', false);
do $$
declare
  v_backup uuid := '00000000-0000-0000-0000-000000000020';
  v_vault uuid := '00000000-0000-0000-0000-000000000010';
  v_fingerprint text := repeat('a', 64);
  v_digest text := repeat('b', 64);
  v_factor text;
  v_request uuid;
begin
  v_factor := public.register_family_handbook_backup(v_backup, v_vault, v_fingerprint);
  if public.verify_family_handbook_backup(v_backup, v_fingerprint, v_digest) then
    raise exception 'Unsealed backups cannot be imported';
  end if;
  perform public.seal_family_handbook_backup(v_backup, v_digest);
  if not public.verify_family_handbook_backup(v_backup, v_fingerprint, v_digest)
     or public.verify_family_handbook_backup(v_backup, v_fingerprint, repeat('c', 64)) then
    raise exception 'Only the sealed backup bytes may be imported';
  end if;
  v_request := public.request_family_handbook_backup(v_backup, v_fingerprint);
  if public.release_family_handbook_backup(v_request, v_backup, v_fingerprint) is not null then
    raise exception 'A pending review must not release the factor';
  end if;
  perform public.review_family_handbook_recovery(v_request, true);
  if public.release_family_handbook_backup(v_request, v_backup, repeat('c', 64)) is not null or
     public.release_family_handbook_backup(v_request, v_backup, v_fingerprint) is distinct from v_factor then
    raise exception 'Only an approved, matching device may fetch the gate';
  end if;
  perform public.complete_family_handbook_backup(v_backup);
  if public.release_family_handbook_backup(v_request, v_backup, v_fingerprint) is not null then
    raise exception 'Completed recovery must not release the factor';
  end if;
end $$;
reset role;
