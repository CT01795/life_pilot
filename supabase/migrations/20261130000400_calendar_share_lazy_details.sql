begin;

create or replace function public.get_my_calendar_sharing_summary()
returns jsonb
language sql stable security definer
set search_path = ''
as $function$
  with viewer as (select public.life_pilot_user_email() as email)
  select jsonb_build_object('invitations', coalesce(jsonb_agg(
    jsonb_build_object('id', invitation.id, 'shared_by', invitation.shared_by,
      'invited_email', invitation.invited_email, 'status', invitation.status,
      'event_count', case when lower(trim(invitation.shared_by)) = viewer.email then (
        select count(*) from public.calendar_share_events selected
        join public.calendar_events event on event.id = selected.event_id
          and lower(trim(event.account)) = viewer.email
        where selected.invitation_id = invitation.id
      ) else null end)
    order by invitation.updated_at desc, invitation.id
  ), '[]'::jsonb))
  from viewer cross join public.calendar_share_invitations invitation
  where auth.uid() is not null and nullif(viewer.email, '') is not null
    and invitation.status in ('pending', 'accepted')
    and (lower(trim(invitation.shared_by)) = viewer.email
      or lower(trim(invitation.invited_email)) = viewer.email);
$function$;

create or replace function public.get_my_sent_calendar_share_events(p_invitation_id uuid)
returns table(invitation_id uuid, event_id text, event_name text, start_date timestamptz)
language sql stable security definer
set search_path = ''
as $function$
  select invitation.id, selected.event_id, event.name, event.start_date
  from public.calendar_share_invitations invitation
  join public.calendar_share_events selected on selected.invitation_id = invitation.id
  join public.calendar_events event on event.id = selected.event_id
    and lower(trim(event.account)) = lower(trim(invitation.shared_by))
  where auth.uid() is not null
    and nullif(public.life_pilot_user_email(), '') is not null
    and invitation.id = p_invitation_id
    and invitation.status in ('pending', 'accepted')
    and lower(trim(invitation.shared_by)) = public.life_pilot_user_email()
  order by event.start_date, event.name, event.id;
$function$;

revoke all on function public.get_my_calendar_sharing_summary(),
  public.get_my_sent_calendar_share_events(uuid) from public, anon;
grant execute on function public.get_my_calendar_sharing_summary(),
  public.get_my_sent_calendar_share_events(uuid) to authenticated, service_role;
notify pgrst, 'reload schema';
commit;
