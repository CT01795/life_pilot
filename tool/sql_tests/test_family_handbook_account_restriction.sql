-- Run only against a fresh disposable database.
\set ON_ERROR_STOP on
create role anon;
create role authenticated;
create schema auth;
create table auth.users (id uuid primary key, email text, raw_app_meta_data jsonb);
create function auth.jwt() returns jsonb language sql stable as $$
  select nullif(current_setting('request.jwt.claims', true), '')::jsonb
$$;
create function auth.uid() returns uuid language sql stable as $$
  select (auth.jwt()->>'sub')::uuid
$$;
grant usage on schema auth to authenticated, anon;
insert into auth.users values
  ('00000000-0000-4000-8000-000000000001', 'minavi@alumni.nccu.edu.tw', '{"role":"admin"}'),
  ('00000000-0000-4000-8000-000000000002', 'other-admin@example.test', '{"role":"admin"}');

\ir ../../supabase/migrations/20261211000300_family_handbook_vault.sql
\ir ../../supabase/migrations/20261211000400_family_handbook_move_cleanup.sql
\ir ../../supabase/migrations/20261221000100_family_handbook_recovery_review.sql
\ir ../../supabase/migrations/20261221000200_family_handbook_backup_gate.sql
\ir ../../supabase/migrations/20270105000100_family_handbook_account_restriction.sql

begin;
insert into public.family_handbook_vaults values
  ('00000000-0000-4000-8000-000000000002',
   '{"vault":"legacy","version":"v1","salt":"synthetic","proof":"synthetic"}');
insert into public.family_handbook_entries values
  ('00000000-0000-4000-8000-000000000002', 'legacy-entry',
   '{"id":"legacy-entry","version":"v1","index":"synthetic","body":"synthetic"}');
insert into public.family_handbook_recovery_requests (id, owner_id, vault_id, device_fingerprint)
values ('00000000-0000-4000-8000-000000000020', '00000000-0000-4000-8000-000000000002',
        '00000000-0000-4000-8000-000000000010', repeat('a',64));

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000002","email":"other-admin@example.test","app_metadata":{"role":"admin"}}';
do $$
declare statement text;
begin
  if public.can_access_private_family_handbook()
     or exists (select from public.family_handbook_vaults)
     or exists (select from public.family_handbook_entries)
     or public.read_my_family_handbook_snapshot() is not null then
    raise exception 'Other administrator could see handbook data';
  end if;
  foreach statement in array array[
    'select public.replace_my_family_handbook_snapshot(null,null)',
    'select public.mutate_my_family_handbook_entry(null,null,null,null)',
    'select public.remove_my_family_handbook_after_move(null,null)',
    'select public.register_family_handbook_backup(null,null,null)',
    'select public.seal_family_handbook_backup(null,null)',
    'select public.request_family_handbook_backup(null,null)',
    'select public.release_family_handbook_backup(null,null,null)',
    'select public.complete_family_handbook_backup(null)',
    'select * from public.list_family_handbook_recovery_requests()',
    'select public.review_family_handbook_recovery(null,true)'
  ] loop
    begin
      execute statement;
      raise exception 'Other administrator could run: %', statement;
    exception when insufficient_privilege then null;
    end;
  end loop;
  if public.verify_family_handbook_backup(null,null,null) then
    raise exception 'Other administrator could verify backup';
  end if;
end $$;

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000002","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_family_handbook() then
    raise exception 'An email claim alone must not authorize another user';
  end if;
end $$;

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000001","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
do $$
declare
  v_request uuid;
  v_backup uuid := '00000000-0000-4000-8000-000000000011';
  v_device text := repeat('a',64);
  v_factor text;
  v_version text;
begin
  if not public.can_access_private_family_handbook()
     or not public.replace_my_family_handbook_snapshot(null,
       '{"header":{"vault":"owner","version":"v1","salt":"synthetic","proof":"synthetic"},"entries":[]}')
     or not public.mutate_my_family_handbook_entry('owner','record',null,
       '{"id":"record","version":"v1","index":"synthetic","body":"synthetic"}') then
    raise exception 'Authorized account lost cloud write access';
  end if;
  if (select count(*) from public.family_handbook_entries) <> 1
     or public.read_my_family_handbook_snapshot()->'header'->>'vault' <> 'owner' then
    raise exception 'Authorized account lost cloud read access';
  end if;

  v_factor := public.register_family_handbook_backup(v_backup, '00000000-0000-4000-8000-000000000010', v_device);
  perform public.seal_family_handbook_backup(v_backup, v_device);
  if not public.verify_family_handbook_backup(v_backup, v_device, v_device) then
    raise exception 'Authorized backup could not be verified';
  end if;
  v_request := public.request_family_handbook_backup(v_backup, v_device);
  if not exists (select from public.list_family_handbook_recovery_requests() r where r.id = v_request and r.can_review)
     or (select count(*) from public.list_family_handbook_recovery_requests()) <> 1 then
    raise exception 'Owner cannot review their request, or other data was disclosed';
  end if;
  if public.release_family_handbook_backup(v_request, v_backup, v_device) is not null then
    raise exception 'Backup released before approval';
  end if;
  begin
    perform public.review_family_handbook_recovery('00000000-0000-4000-8000-000000000020',true);
    raise exception 'Owner reviewed another account''s request';
  exception when insufficient_privilege then null;
  end;
  perform public.review_family_handbook_recovery(v_request,true);
  if public.release_family_handbook_backup(v_request, v_backup, v_device) is distinct from v_factor then
    raise exception 'Authorized approved backup was not released';
  end if;
  perform public.complete_family_handbook_backup(v_backup);
  if public.release_family_handbook_backup(v_request, v_backup, v_device) is not null then
    raise exception 'Completed backup was still releasable';
  end if;
  select envelope->>'version' into v_version from public.family_handbook_vaults;
  if not public.remove_my_family_handbook_after_move('owner',v_version) then
    raise exception 'Authorized cleanup failed';
  end if;
end $$;

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000001","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"member"}}';
do $$ begin
  if public.can_access_private_family_handbook() then
    raise exception 'Non-admin session unexpectedly passed the existing role requirement';
  end if;
end $$;
reset role;
update auth.users set email = 'changed@example.test' where id = '00000000-0000-4000-8000-000000000001';
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000001","email":"minavi@alumni.nccu.edu.tw","app_metadata":{"role":"admin"}}';
do $$ begin
  if public.can_access_private_family_handbook() then
    raise exception 'Stale email claim unexpectedly passed';
  end if;
end $$;
reset role;
rollback;
