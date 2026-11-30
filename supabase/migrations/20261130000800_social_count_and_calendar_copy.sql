begin;

create or replace function public.count_playable_social_questions(p_level integer, p_question_bank text)
returns bigint language sql stable security invoker set search_path = '' as $$
  select count(*) from public.game_social_scenarios s
  where auth.uid() is not null
    and s.owner_id = case p_question_bank
      when 'admin' then 'cd55646b-7924-4413-9cd0-b75de0b9f605'::uuid
      when 'mine' then auth.uid() end
    and s.is_active is true and s.level <= p_level
    and exists (select 1 from public.game_social_choices c
      where c.scenario_id = s.id offset 2 limit 1);
$$;

create or replace function public.add_my_recommendation_to_calendar(
  p_kind text, p_event jsonb, p_day_start timestamptz, p_day_end timestamptz,
  p_allow_duplicate boolean default false
)
returns jsonb language plpgsql security invoker set search_path = '' as $$
declare
  v_owner text := public.life_pilot_user_email();
  v_event public.calendar_events%rowtype;
  v_duplicate boolean;
begin
  if auth.uid() is null or nullif(v_owner, '') is null then
    raise exception 'authentication_required' using errcode='42501';
  end if;
  if p_kind is null or p_kind not in ('event','place') or jsonb_typeof(p_event) is distinct from 'object'
    or p_day_start is null or p_day_end is null or p_day_end <= p_day_start then
    raise exception 'invalid_calendar_copy' using errcode='22023';
  end if;

  v_event := jsonb_populate_record(null::public.calendar_events, p_event);
  if nullif(trim(v_event.id), '') is null or nullif(trim(v_event.name), '') is null
     or v_event.start_date is null or v_event.start_date < p_day_start or v_event.start_date >= p_day_end then
    raise exception 'invalid_calendar_copy' using errcode='22023';
  end if;

  perform pg_advisory_xact_lock(hashtextextended('life_pilot_recommendation_copy:' || v_owner, 0));
  v_duplicate := case when p_kind = 'event' then exists (
    select 1 from public.calendar_events e where e.id = v_event.id and lower(trim(e.account)) = v_owner
  ) else public.calendar_has_recommended_place(v_event.name, v_event.country, v_event.city,
    v_event.location, p_day_start, p_day_end) end;
  if v_duplicate and not coalesce(p_allow_duplicate, false) then
    return jsonb_build_object('duplicate', true);
  end if;
  if v_duplicate then v_event.id := gen_random_uuid()::text; end if;

  insert into public.calendar_events(id, account, master_url, start_date, end_date, start_time, end_time,
    country, city, location, name, type, description, is_completed)
  values(v_event.id, v_owner, v_event.master_url, v_event.start_date, null, v_event.start_time, v_event.end_time,
    v_event.country, v_event.city, v_event.location, v_event.name, v_event.type, v_event.description, false);
  return jsonb_build_object('duplicate', false, 'id', v_event.id);
end;
$$;

revoke all on function public.count_playable_social_questions(integer, text),
  public.add_my_recommendation_to_calendar(text, jsonb, timestamptz, timestamptz, boolean) from public, anon;
grant execute on function public.count_playable_social_questions(integer, text),
  public.add_my_recommendation_to_calendar(text, jsonb, timestamptz, timestamptz, boolean) to authenticated, service_role;
notify pgrst, 'reload schema';
commit;
