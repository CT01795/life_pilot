begin;

create or replace function public.get_my_sent_calendar_share_event_page(
  p_invitation_id uuid, p_after jsonb default null, p_limit integer default 20
)
returns jsonb
language sql stable security definer
set search_path = ''
as $$
  with viewer as (
    select public.life_pilot_user_email() as email,
      least(greatest(coalesce(p_limit, 20), 1), 50) as page_size
  ), candidates as materialized (
    select i.id as invitation_id, selected.event_id, event.name as event_name,
      event.start_date, coalesce(event.start_date, 'infinity'::timestamptz) as sort_date,
      coalesce(event.name, '') as sort_name
    from viewer v
    join public.calendar_share_invitations i on i.id = p_invitation_id
      and lower(trim(i.shared_by)) = v.email
    join public.calendar_share_events selected on selected.invitation_id = i.id
    join public.calendar_events event on event.id = selected.event_id
      and lower(trim(event.account)) = v.email
    where auth.uid() is not null and nullif(v.email, '') is not null
      and i.status in ('pending', 'accepted')
      and (p_after is null or (
        coalesce(event.start_date, 'infinity'::timestamptz), coalesce(event.name, ''), selected.event_id
      ) > ((p_after->>'date')::timestamptz, p_after->>'name', p_after->>'id'))
    order by sort_date, sort_name, selected.event_id
    limit (select page_size + 1 from viewer)
  ), visible as materialized (
    select * from candidates order by sort_date, sort_name, event_id
    limit (select page_size from viewer)
  )
  select jsonb_build_object(
    'events', coalesce((select jsonb_agg(jsonb_build_object(
      'invitation_id', invitation_id, 'event_id', event_id,
      'event_name', event_name, 'start_date', start_date
    ) order by sort_date, sort_name, event_id) from visible), '[]'::jsonb),
    'next_cursor', case when (select count(*) from candidates) > (select page_size from viewer)
      then (select jsonb_build_object('date', sort_date, 'name', sort_name, 'id', event_id)
            from visible order by sort_date desc, sort_name desc, event_id desc limit 1)
    end
  );
$$;

revoke all on function public.get_my_sent_calendar_share_event_page(uuid,jsonb,integer) from public, anon;
grant execute on function public.get_my_sent_calendar_share_event_page(uuid,jsonb,integer) to authenticated, service_role;
notify pgrst, 'reload schema';
commit;
