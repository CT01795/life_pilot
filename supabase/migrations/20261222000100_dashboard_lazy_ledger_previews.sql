begin;

-- Keep the existing signatures for older clients. New callers opt out of
-- personal-ledger preview rows without changing totals or access checks.
create or replace function public.get_my_dashboard_ledger_summary(
  p_kind text,
  p_account_id uuid,
  p_day_start timestamptz,
  p_day_end timestamptz,
  p_include_preview boolean
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_email text := public.life_pilot_user_email();
  v_result jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_kind not in ('accounting', 'points')
     or p_account_id is null
     or p_day_start is null
     or p_day_end is null
     or p_day_end <= p_day_start then
    raise exception 'invalid_dashboard_ledger_request' using errcode = '22023';
  end if;

  if p_kind = 'accounting' then
    select jsonb_build_object(
      'total', a.balance,
      'currency', coalesce(nullif(trim(a.main_currency), ''), 'TWD'),
      'today_total', coalesce((
        select sum(d.value)
        from public.accounting_detail d
        where d.account_id = a.id
          and d.currency = a.main_currency
          and d.date >= p_day_start
          and d.date < p_day_end
      ), 0),
      'records', case when p_include_preview then coalesce((
        select jsonb_agg(to_jsonb(preview) order by preview.date desc, preview.id desc)
        from (
          select d.id, d.description, d.value, d.currency,
                 d.created_at, d.date, d."group"
          from public.accounting_detail d
          where d.account_id = a.id
            and d.currency = a.main_currency
            and d.date >= p_day_start
            and d.date < p_day_end
          order by d.date desc, d.id desc
          limit 5
        ) preview
      ), '[]'::jsonb) else '[]'::jsonb end
    ) into v_result
    from public.accounting_account a
    where a.id = p_account_id
      and a.is_valid is true
      and lower(trim(a.created_by)) = v_email;
  else
    select jsonb_build_object(
      'total', a.points,
      'today_total', coalesce((
        select sum(d.value)
        from public.point_record_detail d
        where d.account_id = a.id
          and d.date >= p_day_start
          and d.date < p_day_end
      ), 0),
      'records', case when p_include_preview then coalesce((
        select jsonb_agg(to_jsonb(preview) order by preview.date desc, preview.id desc)
        from (
          select d.id, d.description, d.type, d.value,
                 d.created_at, d.date, d."group"
          from public.point_record_detail d
          where d.account_id = a.id
            and d.date >= p_day_start
            and d.date < p_day_end
          order by d.date desc, d.id desc
          limit 5
        ) preview
      ), '[]'::jsonb) else '[]'::jsonb end
    ) into v_result
    from public.point_record_account a
    where a.id = p_account_id
      and a.is_valid is true
      and lower(trim(a.created_by)) = v_email;
  end if;

  return v_result;
end;
$$;

create or replace function public.get_or_create_my_dashboard_core(
  p_expected_email text,
  p_day_start timestamptz,
  p_day_end timestamptz,
  p_include_preview boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := public.life_pilot_user_email();
  v_setting public.dashboard_setting%rowtype;
  v_accounting jsonb;
  v_points jsonb;
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if lower(trim(coalesce(p_expected_email, ''))) <> v_email then
    raise exception 'account_mismatch' using errcode = '42501';
  end if;
  if p_day_start is null or p_day_end is null or p_day_end <= p_day_start then
    raise exception 'invalid_dashboard_day' using errcode = '22023';
  end if;

  insert into public.dashboard_setting(
    account, recommend_event_city, recommend_place_city, language
  ) values (v_email, '台北', '台北', 'zh')
  on conflict (account) do nothing;

  select * into v_setting
  from public.dashboard_setting setting
  where lower(trim(setting.account)) = v_email
  limit 1;

  if v_setting.accounting_account_id is not null then
    v_accounting := public.get_my_dashboard_ledger_summary(
      'accounting', v_setting.accounting_account_id,
      p_day_start, p_day_end, p_include_preview
    );
  end if;
  if v_setting.point_account_id is not null then
    v_points := public.get_my_dashboard_ledger_summary(
      'points', v_setting.point_account_id,
      p_day_start, p_day_end, p_include_preview
    );
  end if;

  return jsonb_build_object(
    'setting', jsonb_build_object(
      'recommend_event_city', v_setting.recommend_event_city,
      'recommend_place_city', v_setting.recommend_place_city,
      'language', v_setting.language,
      'accounting_account_id', v_setting.accounting_account_id,
      'accounting_account_name', v_setting.accounting_account_name,
      'point_account_id', v_setting.point_account_id,
      'point_account_name', v_setting.point_account_name
    ),
    'accounting', v_accounting,
    'points', v_points
  );
end;
$$;

create or replace function public.get_or_create_my_dashboard_core_v2(
  p_expected_email text, p_month_start timestamptz, p_month_end timestamptz,
  p_day_start timestamptz, p_day_end timestamptz,
  p_include_preview boolean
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
  v_shared := public.get_my_ledger_home_snapshots(p_month_start,p_month_end,p_day_start,p_day_end);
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

revoke all on function public.get_my_dashboard_ledger_summary(text, uuid, timestamptz, timestamptz, boolean) from public, anon;
grant execute on function public.get_my_dashboard_ledger_summary(text, uuid, timestamptz, timestamptz, boolean) to authenticated, service_role;

revoke all on function public.get_or_create_my_dashboard_core(text, timestamptz, timestamptz, boolean) from public, anon, authenticated, service_role;

revoke all on function public.get_or_create_my_dashboard_core_v2(text, timestamptz, timestamptz, timestamptz, timestamptz, boolean) from public, anon;
grant execute on function public.get_or_create_my_dashboard_core_v2(text, timestamptz, timestamptz, timestamptz, timestamptz, boolean) to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
