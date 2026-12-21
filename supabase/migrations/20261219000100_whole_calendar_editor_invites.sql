begin;

-- Whole-calendar grants are deliberately disjoint from selected-event invites.
create table public.calendar_editor_invitations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  viewer_id uuid not null references auth.users(id) on delete cascade,
  shared_by text not null,
  invited_email text not null,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined', 'revoked')),
  updated_at timestamptz not null default now(),
  unique (owner_id, viewer_id),
  check (owner_id <> viewer_id)
);
create index calendar_editor_invitations_viewer
  on public.calendar_editor_invitations (viewer_id, status);
alter table public.calendar_editor_invitations enable row level security;
revoke all on public.calendar_editor_invitations from public, anon, authenticated;

-- Both kinds count against the same allowance. Serialize additions per owner,
-- including selected-event invitations, to keep the limit atomic.
create or replace function public.life_pilot_enforce_calendar_share_quota()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_owner text := lower(trim(new.shared_by)); v_limit bigint; v_used bigint;
begin
  if new.status not in ('pending', 'accepted')
     or (tg_op = 'UPDATE' and old.status in ('pending', 'accepted')) then
    return new;
  end if;
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('calendar-share:' || v_owner, 0));
  perform public.life_pilot_raise_if_quota_reached('calendar_shares');
  if public.life_pilot_is_admin() or exists (
    select 1 from public.get_quota_free_period() p where p.is_active
  ) then return new; end if;
  v_limit := public.life_pilot_plan_limit('calendar_shares');
  if v_limit is null then raise exception 'quota'; end if;
  if v_limit < 0 then return new; end if;
  select
    (select count(*) from public.calendar_share_invitations i
      where lower(trim(i.shared_by)) = v_owner and i.status in ('pending','accepted'))
    + (select count(*) from public.calendar_editor_invitations i
      where i.shared_by = v_owner and i.status in ('pending','accepted'))
  into v_used;
  if v_used >= v_limit then raise exception 'quota'; end if;
  return new;
end;
$$;
revoke all on function public.life_pilot_enforce_calendar_share_quota() from public, anon, authenticated;

create trigger calendar_editor_share_quota
before insert or update of status on public.calendar_editor_invitations
for each row execute function public.life_pilot_enforce_calendar_share_quota();

create function public.invite_calendar_editors(p_emails text[])
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_owner uuid := auth.uid();
  v_email text := public.life_pilot_user_email();
  v_recipient text;
  v_viewer uuid;
begin
  if v_owner is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if coalesce(cardinality(p_emails), 0) not between 1 and 50 then
    raise exception 'invalid_email' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('calendar-share:' || v_email, 0));
  for v_recipient in select distinct lower(trim(e)) from unnest(p_emails) e loop
    if nullif(v_recipient, '') is null or v_recipient = v_email then
      raise exception 'invalid_email' using errcode = '22023';
    end if;
    select u.id into v_viewer from auth.users u where lower(trim(u.email)) = v_recipient;
    if v_viewer is null then raise exception 'user_not_found'; end if;
    update public.calendar_editor_invitations
    set status = 'pending', shared_by = v_email, invited_email = v_recipient,
        updated_at = now()
    where owner_id = v_owner and viewer_id = v_viewer
      and (status not in ('pending','accepted') or shared_by <> v_email
           or invited_email <> v_recipient);
    if not found and not exists (
      select 1 from public.calendar_editor_invitations
      where owner_id = v_owner and viewer_id = v_viewer
    ) then
      insert into public.calendar_editor_invitations(owner_id, viewer_id, shared_by, invited_email)
      values (v_owner, v_viewer, v_email, v_recipient);
    end if;
  end loop;
end;
$$;

create function public.respond_calendar_editor_invitation(p_id uuid, p_accept boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.calendar_editor_invitations
  set status = case when p_accept then 'accepted' else 'declined' end, updated_at = now()
  where id = p_id and viewer_id = auth.uid()
    and invited_email = public.life_pilot_user_email()
    and (status = 'pending' or (not p_accept and status = 'accepted'));
  if not found then raise exception 'Invitation cannot be updated' using errcode = '42501'; end if;
end;
$$;

create function public.revoke_calendar_editor_invitation(p_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.calendar_editor_invitations set status = 'revoked', updated_at = now()
  where id = p_id and owner_id = auth.uid() and status in ('pending','accepted');
  if not found then raise exception 'Invitation not found' using errcode = '42501'; end if;
end;
$$;

create function public.get_my_calendar_editor_invitations()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', i.id, 'shared_by', i.shared_by, 'invited_email', i.invited_email,
    'status', i.status, 'whole_calendar', true
  ) order by i.updated_at desc), '[]'::jsonb)
  from public.calendar_editor_invitations i
  where i.status in ('pending','accepted') and (
    i.owner_id = auth.uid() or
    (i.viewer_id = auth.uid() and i.invited_email = public.life_pilot_user_email())
  );
$$;

-- Read only current accepted grants bound to both account IDs and addresses.
create function public.get_my_editable_calendar_events(
  p_start timestamptz, p_end timestamptz
)
returns setof public.calendar_events language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null or p_start is null or p_end is null
     or p_end <= p_start or p_end > p_start + interval '62 days' then
    raise exception 'Invalid calendar scope' using errcode = '22023';
  end if;
  return query select e.* from public.calendar_events e
    join public.calendar_editor_invitations i on i.shared_by = lower(trim(e.account))
    join auth.users owner on owner.id = i.owner_id and lower(trim(owner.email)) = i.shared_by
    where i.viewer_id = auth.uid() and i.invited_email = public.life_pilot_user_email()
      and i.status = 'accepted' and not coalesce(e.is_holiday, false)
      and e.start_date < p_end and coalesce(e.end_date, e.start_date) >= p_start
    order by e.start_date, e.id, e.account;
end;
$$;

-- Do not widen the calendar_events UPDATE/DELETE policies. The explicit RPC
-- holds the grant row through the write, so revoke and edit serialize.
create function public.mutate_shared_calendar_event(
  p_owner text, p_event_id text, p_fields jsonb
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_event public.calendar_events; v_owner text := lower(trim(p_owner));
begin
  perform 1 from public.calendar_editor_invitations i
    join auth.users o on o.id = i.owner_id and lower(trim(o.email)) = i.shared_by
    where i.shared_by = v_owner and i.viewer_id = auth.uid()
      and i.invited_email = public.life_pilot_user_email()
      and i.status = 'accepted' for share of i;
  if not found then raise exception 'Calendar editor access denied' using errcode = '42501'; end if;

  if p_fields is null then
    delete from public.calendar_events
    where id = p_event_id and account = p_owner and not coalesce(is_holiday,false)
    returning * into v_event;
  else
    if jsonb_typeof(p_fields) <> 'object' or nullif(trim(p_fields->>'name'), '') is null then
      raise exception 'A valid calendar draft is required' using errcode = '22023';
    end if;
    v_event := jsonb_populate_record(null::public.calendar_events, p_fields);
    if v_event.start_date is null or v_event.end_date < v_event.start_date then
      raise exception 'Invalid calendar date range' using errcode = '22023';
    end if;
    update public.calendar_events set
      name = v_event.name, start_date = v_event.start_date, end_date = v_event.end_date,
      start_time = v_event.start_time, end_time = v_event.end_time,
      country = v_event.country, city = v_event.city, location = v_event.location,
      type = v_event.type, description = v_event.description, master_url = v_event.master_url,
      sub_events = v_event.sub_events, map_lat = v_event.map_lat, map_lng = v_event.map_lng
    where id = p_event_id and account = p_owner and not coalesce(is_holiday,false)
    returning * into v_event;
  end if;
  if not found then raise exception 'Calendar event not found' using errcode = 'P0002'; end if;
  return to_jsonb(v_event);
end;
$$;

revoke all on function public.invite_calendar_editors(text[]),
  public.respond_calendar_editor_invitation(uuid,boolean),
  public.revoke_calendar_editor_invitation(uuid),
  public.get_my_calendar_editor_invitations(),
  public.get_my_editable_calendar_events(timestamptz,timestamptz),
  public.mutate_shared_calendar_event(text,text,jsonb) from public, anon, authenticated;
grant execute on function public.invite_calendar_editors(text[]),
  public.respond_calendar_editor_invitation(uuid,boolean),
  public.revoke_calendar_editor_invitation(uuid),
  public.get_my_editable_calendar_events(timestamptz,timestamptz),
  public.mutate_shared_calendar_event(text,text,jsonb) to authenticated;

-- One panel read, including the capability marker for staged deployment.
create or replace function public.get_my_calendar_sharing_panel()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_panel jsonb; v_whole jsonb; v_share_usage jsonb;
begin
  if auth.uid() is null then raise exception 'authentication_required' using errcode = '42501'; end if;
  v_panel := public.get_my_calendar_sharing_summary();
  v_whole := public.get_my_calendar_editor_invitations();
  begin
    if not public.life_pilot_is_admin() and public.life_pilot_has_plan_configuration('cloud') then
      v_share_usage := jsonb_build_object('resource', 'calendar_shares',
        'used', public.life_pilot_my_usage('calendar_shares') + (
          select count(*) from public.calendar_editor_invitations
          where owner_id = auth.uid() and status in ('pending','accepted')
        ),
        'quota', case when exists (select 1 from public.get_quota_free_period() p where p.is_active)
          then -1 else public.life_pilot_plan_limit('calendar_shares') end);
    end if;
  exception when others then
    v_share_usage := null;
  end;
  return v_panel || jsonb_build_object(
    'invitations', coalesce(v_panel->'invitations','[]'::jsonb) || v_whole,
    'share_usage', v_share_usage, 'whole_calendar_available', true
  );
end;
$$;

-- The dashboard is a separate SECURITY DEFINER read; keep its own explicit
-- visibility predicate rather than relying on calendar_events RLS.
create or replace function public.get_or_create_my_dashboard_core_v2(
  p_expected_email text, p_month_start timestamptz, p_month_end timestamptz,
  p_day_start timestamptz, p_day_end timestamptz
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
  v_core := public.get_or_create_my_dashboard_core(p_expected_email, p_day_start, p_day_end);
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

-- Moving the owner's cloud calendar to this device revokes outgoing grants;
-- receiving someone else's calendar is not part of that destructive move.
create or replace function public.delete_cloud_records_and_revoke_shares_after_local_copy(
  p_records jsonb
)
returns integer language plpgsql security definer set search_path = '' as $$
declare v_count integer; v_email text := public.life_pilot_user_email();
begin
  if auth.uid() is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  v_count := public.delete_cloud_records_after_local_copy(p_records);
  delete from public.calendar_share_events selected
  using public.calendar_share_invitations i
  where selected.invitation_id = i.id and lower(trim(i.shared_by)) = v_email;
  update public.calendar_share_invitations
  set status = 'revoked', updated_at = now()
  where lower(trim(shared_by)) = v_email and status in ('pending','accepted');
  update public.calendar_editor_invitations
  set status = 'revoked', updated_at = now()
  where owner_id = auth.uid() and status in ('pending','accepted');
  return v_count;
end;
$$;

notify pgrst, 'reload schema';
commit;
