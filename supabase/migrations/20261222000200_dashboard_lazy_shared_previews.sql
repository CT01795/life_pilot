begin;

-- Keep the existing RPC signatures for older clients. A collapsed shared
-- ledger needs authorized aggregates, not a scan and sort of preview rows.
create or replace function public.get_my_ledger_home_totals(
  p_month_start timestamptz,
  p_month_end timestamptz,
  p_day_start timestamptz,
  p_day_end timestamptz,
  p_share_id uuid
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with eligible as materialized (
    select
      s.id as share_id,
      s.kind,
      s.account_id,
      coalesce(a.account, p.account)::text as account_name,
      a.main_currency
    from public.ledger_home_links h
    join public.ledger_read_shares s
      on s.id = h.share_id
     and s.recipient_id = h.recipient_id
     and s.kind = h.kind
    join auth.users recipient on recipient.id = s.recipient_id
    join auth.users owner_user on owner_user.id = s.owner_id
    left join public.accounting_account a
      on s.kind = 'accounting'
     and a.id::text = s.account_id
     and lower(trim(a.created_by)) = lower(trim(owner_user.email))
     and a.is_valid
    left join public.point_record_account p
      on s.kind = 'points'
     and p.id::text = s.account_id
     and lower(trim(p.created_by)) = lower(trim(owner_user.email))
     and p.is_valid
    where recipient.id = auth.uid()
      and (p_share_id is null or s.id = p_share_id)
      and (recipient.banned_until is null or recipient.banned_until <= now())
      and public.life_pilot_ledger_share_owner_eligible(s.owner_id)
      and (
        (a.id is not null and nullif(trim(a.main_currency), '') is not null)
        or p.id is not null
      )
  ), accounting_totals as (
    select
      link.share_id,
      jsonb_build_object(
        'total', coalesce(sum(detail.value), 0),
        'currency', link.main_currency,
        'month', coalesce(sum(detail.value) filter (
          where detail.date >= p_month_start and detail.date < p_month_end
        ), 0),
        'today', coalesce(sum(detail.value) filter (
          where detail.date >= p_day_start and detail.date < p_day_end
        ), 0)
      ) as totals
    from eligible link
    left join public.accounting_detail detail
      on link.kind = 'accounting'
     and detail.account_id::text = link.account_id
     and detail.currency = link.main_currency
     and detail.date is not null
    where link.kind = 'accounting'
    group by link.share_id, link.main_currency
  ), point_totals as (
    select
      link.share_id,
      jsonb_build_object(
        'total', coalesce(sum(detail.value), 0),
        'month', coalesce(sum(detail.value) filter (
          where detail.date >= p_month_start and detail.date < p_month_end
        ), 0),
        'today', coalesce(sum(detail.value) filter (
          where detail.date >= p_day_start and detail.date < p_day_end
        ), 0)
      ) as totals
    from eligible link
    left join public.point_record_detail detail
      on link.kind = 'points'
     and detail.account_id::text = link.account_id
     and detail.date is not null
    where link.kind = 'points'
    group by link.share_id
  ), totals as (
    select * from accounting_totals
    union all
    select * from point_totals
  )
  select coalesce(jsonb_agg(
    jsonb_build_object(
      'share_id', link.share_id,
      'kind', link.kind,
      'account_name', link.account_name,
      'snapshot', jsonb_build_object(
        'totals', total_row.totals,
        'entries', '[]'::jsonb
      )
    ) order by link.kind
  ), '[]'::jsonb)
  from eligible link
  join totals total_row on total_row.share_id = link.share_id;
$$;

create or replace function public.get_or_create_my_dashboard_core_v2(
  p_expected_email text, p_month_start timestamptz, p_month_end timestamptz,
  p_day_start timestamptz, p_day_end timestamptz,
  p_include_preview boolean,
  p_include_shared_preview boolean
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_email text := public.life_pilot_user_email();
  v_core jsonb;
  v_shared jsonb;
  v_today_events jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_month_start is null or p_month_end is null or p_day_start is null
     or p_day_end is null or p_month_end <= p_month_start
     or p_month_end > p_month_start + interval '32 days'
     or p_day_end <= p_day_start or p_day_end > p_day_start + interval '26 hours'
     or p_day_start < p_month_start or p_day_end > p_month_end then
    raise exception 'Invalid dashboard date boundary' using errcode = '22023';
  end if;
  v_core := public.get_or_create_my_dashboard_core(p_expected_email, p_day_start, p_day_end, p_include_preview);
  v_shared := case when p_include_shared_preview
    then public.get_my_ledger_home_snapshots(p_month_start,p_month_end,p_day_start,p_day_end)
    else public.get_my_ledger_home_totals(p_month_start,p_month_end,p_day_start,p_day_end,null)
  end;
  select coalesce(jsonb_agg(to_jsonb(rows) order by rows.start_date, rows.start_time nulls last, rows.id),'[]')
  into v_today_events
  from (
    select event.id,event.name,event.start_date,event.start_time,event.end_date,event.end_time,
      event.country,event.city,event.location,event.type,event.is_free,event.master_url,
      event.is_completed,event.account, lower(trim(event.account)) <> v_email as is_shared
    from public.calendar_events event
    where not coalesce(event.is_completed,false)
      and event.start_date < p_day_start + interval '3 days'
      and (
        coalesce(event.end_date,event.start_date) >= p_day_start or (
          lower(trim(event.account)) = v_email
          and coalesce(event.end_date,event.start_date) >= p_day_start - interval '3 days'
        )
      )
      and (
        lower(trim(event.account)) = v_email
        or exists (
          select 1 from public.calendar_share_invitations i
          join public.calendar_share_events selected on selected.invitation_id = i.id
          where i.status = 'accepted' and selected.event_id = event.id
            and lower(trim(i.shared_by)) = lower(trim(event.account))
            and lower(trim(i.invited_email)) = v_email
        )
        or (not coalesce(event.is_holiday,false) and exists (
          select 1 from public.calendar_editor_invitations i
          join auth.users o on o.id = i.owner_id and lower(trim(o.email)) = i.shared_by
          where i.shared_by = lower(trim(event.account))
            and i.viewer_id = auth.uid() and i.invited_email = v_email
            and i.status = 'accepted'
        ))
      )
  ) rows;
  return v_core || jsonb_build_object('shared_ledgers',v_shared,'today_events',v_today_events);
end;
$$;

revoke all on function public.get_my_ledger_home_totals(timestamptz, timestamptz, timestamptz, timestamptz, uuid) from public, anon;
grant execute on function public.get_my_ledger_home_totals(timestamptz, timestamptz, timestamptz, timestamptz, uuid) to authenticated, service_role;
revoke all on function public.get_or_create_my_dashboard_core_v2(text, timestamptz, timestamptz, timestamptz, timestamptz, boolean, boolean) from public, anon;
grant execute on function public.get_or_create_my_dashboard_core_v2(text, timestamptz, timestamptz, timestamptz, timestamptz, boolean, boolean) to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
