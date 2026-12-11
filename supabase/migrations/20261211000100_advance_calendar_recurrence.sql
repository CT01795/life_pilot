begin;

create function public.advance_my_calendar_recurrence(
  p_source_id text, p_expected jsonb, p_next jsonb
) returns boolean
language plpgsql security invoker set search_path = '' set timezone = 'UTC'
as $$
declare
  v_owner text := public.life_pilot_user_email();
  v_source public.calendar_events%rowtype;
  v_expected public.calendar_events%rowtype;
  v_next public.calendar_events%rowtype;
begin
  if auth.uid() is null or nullif(v_owner, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  v_expected := jsonb_populate_record(null::public.calendar_events, p_expected);
  v_next := jsonb_populate_record(null::public.calendar_events, p_next);
  select e.* into v_source from public.calendar_events e
    where e.id = p_source_id and lower(trim(e.account)) = v_owner
    for update;
  if not found or coalesce(v_source.is_holiday, false)
     or v_source.repeat_options is null or v_source.repeat_options = 'once'
     or v_source.repeat_options is distinct from v_expected.repeat_options
     or v_source.start_date is distinct from v_expected.start_date
     or v_source.end_date is distinct from v_expected.end_date then
    return false;
  end if;
  if nullif(trim(v_next.id), '') is null or v_next.id = p_source_id
     or v_next.start_date is null or v_source.start_date is null
     or v_next.start_date <= v_source.start_date then
    raise exception 'invalid_calendar_recurrence' using errcode = '22023';
  end if;
  update public.calendar_events e set repeat_options = 'once'
    where e.id = p_source_id and lower(trim(e.account)) = v_owner;
  if not found then return false; end if;

  v_source.id := v_next.id;
  v_source.start_date := v_next.start_date;
  v_source.end_date := v_next.end_date;
  v_source.sub_events := v_next.sub_events;
  v_source.is_completed := false;
  insert into public.calendar_events select (v_source).*;
  return true;
end;
$$;

revoke all on function public.advance_my_calendar_recurrence(text, jsonb, jsonb) from public, anon;
grant execute on function public.advance_my_calendar_recurrence(text, jsonb, jsonb) to authenticated;
notify pgrst, 'reload schema';
commit;
