-- Run against a fresh disposable PostgreSQL database.
\set ON_ERROR_STOP on
create role anon;
create role authenticated;
create schema auth;
create function auth.uid() returns uuid language sql stable as $$
  select '00000000-0000-4000-8000-000000000001'::uuid
$$;
create function public.life_pilot_user_email() returns text language sql stable as $$
  select 'ledger@example.test'
$$;
create table public.accounting_account(
  id uuid primary key, created_by text, is_valid boolean, balance numeric
);
create table public.accounting_detail(
  id uuid primary key, account_id uuid, created_at timestamptz, date timestamptz,
  primary_category text, "group" text, description text, type text,
  value numeric, currency text
);
grant usage on schema auth to authenticated;
grant select on public.accounting_account, public.accounting_detail to authenticated;
\ir ../../supabase/migrations/20270106000100_ledger_explorer_date_filter.sql
begin;
insert into public.accounting_account values
  ('00000000-0000-4000-8000-000000000002','ledger@example.test',true,280),
  ('00000000-0000-4000-8000-000000000003','another@example.test',true,0);
insert into public.accounting_detail (id,account_id,date,description,type,value,currency)
select gen_random_uuid(),'00000000-0000-4000-8000-000000000002',
  day,'tea','balance',amount,'TWD'
from (values ('2026-12-02T16:00:00Z'::timestamptz,12),
             ('2026-12-03T15:59:59Z',-2),
             ('2026-12-02T15:59:59Z',100),
             ('2026-12-03T16:00:00Z',170)) as rows(day,amount);
set local role authenticated;
do $$
declare
  id uuid := '00000000-0000-4000-8000-000000000002';
  first_page jsonb;
  second_page jsonb;
begin
  first_page := public.get_my_ledger_explorer_page_v3(
    'accounting',id,'balance','tea',null,null,'TWD',0,1,null,
    '2026-12-03 00:00:00+08','2026-12-04 00:00:00+08');
  second_page := public.get_my_ledger_explorer_page_v3(
    'accounting',id,'balance','tea',null,null,'TWD',1,1,null,
    '2026-12-03 00:00:00+08','2026-12-04 00:00:00+08');
  if first_page->>'positive' <> '12' or first_page->>'negative' <> '-2'
    or first_page->>'account_total' <> '280' or first_page->>'next_offset' <> '1'
    or first_page->'rows'->0->>'value' <> '-2'
    or second_page->'rows'->0->>'value' <> '12'
    or second_page ? 'positive' then
    raise exception 'Wrong date filtering, totals or cursor';
  end if;
  begin
    perform public.get_my_ledger_explorer_page_v3(
      'accounting','00000000-0000-4000-8000-000000000003','balance',
      '',null,null,'TWD',0,1,null,'2026-12-03','2026-12-04');
    raise exception 'Another account was readable';
  exception when insufficient_privilege then null;
  end;
end $$;
rollback;
