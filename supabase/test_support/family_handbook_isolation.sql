-- Run only against a fresh disposable PostgreSQL database, never production.
\set ON_ERROR_STOP on
create role anon;
create role authenticated;
create schema auth;
create table auth.users (id uuid primary key);
create function auth.jwt() returns jsonb language sql stable as $$
  select nullif(current_setting('request.jwt.claims', true), '')::jsonb
$$;
create function auth.uid() returns uuid language sql stable as $$
  select (auth.jwt()->>'sub')::uuid
$$;
grant usage on schema auth to authenticated, anon;
insert into auth.users values ('00000000-0000-4000-8000-000000000001'),
  ('00000000-0000-4000-8000-000000000002'), ('00000000-0000-4000-8000-000000000003');
\ir ../migrations/20261211000300_family_handbook_vault.sql
\ir ../migrations/20261211000400_family_handbook_move_cleanup.sql

set role authenticated;
set request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';
do $$
begin
  if not public.replace_my_family_handbook_snapshot(null,
    '{"header":{"vault":"a","version":"v1","salt":"cipher-salt","proof":"cipher-proof"},"entries":[]}'
  ) then raise exception 'Owner could not initialize vault'; end if;
  if not public.mutate_my_family_handbook_entry('a','entry',null,
    '{"id":"entry","version":"entry-v1","index":"cipher-index","body":"cipher-body"}'
  ) then raise exception 'Owner could not write entry'; end if;
  if public.mutate_my_family_handbook_entry('a','entry','obsolete-version',null)
    then raise exception 'Stale delete was accepted'; end if;
  if (select count(*) from public.family_handbook_entries) <> 1
    then raise exception 'Owner lost access to entry'; end if;
end $$;

set request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000002","app_metadata":{"role":"admin"}}';
do $$
begin
  if (select count(*) from public.family_handbook_vaults) <> 0
     or (select count(*) from public.family_handbook_entries) <> 0
     or public.read_my_family_handbook_snapshot() is not null
     or public.mutate_my_family_handbook_entry('a','entry','entry-v1',null)
     or public.remove_my_family_handbook_after_move('a','v1')
  then raise exception 'A second admin accessed another account'; end if;
end $$;

set request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000003","app_metadata":{"role":"user"}}';
do $$
begin
  begin
    perform public.replace_my_family_handbook_snapshot(null,
      '{"header":{"vault":"b","version":"v1","salt":"cipher-salt","proof":"cipher-proof"},"entries":[]}');
    raise exception 'Non-admin initialized a vault';
  exception when insufficient_privilege then
    null;
  end;
end $$;
set request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000001","app_metadata":{"role":"admin"}}';
do $$
declare v_version text;
begin
  if public.remove_my_family_handbook_after_move('a','v1') then
    raise exception 'Stale vault version was removed';
  end if;
  select envelope->>'version' into v_version from public.family_handbook_vaults;
  if not public.remove_my_family_handbook_after_move('a', v_version) then
    raise exception 'Verified source was not removed';
  end if;
  if public.read_my_family_handbook_snapshot() is not null
     or exists (select 1 from public.family_handbook_entries) then
    raise exception 'Source vault or records remain';
  end if;
end $$;
reset role;
