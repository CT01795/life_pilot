begin;

-- A narrow transition for authors: no arbitrary update or publication grant.
create function public.unpublish_my_recommendation(
  p_kind text, p_id text, p_expected_account text
)
returns void
language plpgsql volatile security definer set search_path = ''
as $$
declare
  v_owner text;
  v_public boolean;
  v_event_id public.recommended_events.id%type;
  v_place_id public.recommended_attractions.id%type;
begin
  select nullif(lower(btrim(u.email)), '') into v_owner
  from auth.users u where u.id = auth.uid();
  if v_owner is null or (auth.jwt()->>'is_anonymous') = 'true' then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if lower(btrim(p_expected_account)) is distinct from v_owner then
    raise exception 'recommendation_account_changed' using errcode = '42501';
  end if;
  if p_kind is null or p_kind not in ('event', 'place') or nullif(btrim(p_id), '') is null then
    raise exception 'invalid_recommended_content' using errcode = '22023';
  end if;

  if p_kind = 'event' then
    v_event_id := p_id;
    select e.is_approved into v_public from public.recommended_events e
    where e.id = v_event_id and lower(btrim(e.account)) = v_owner for update;
  else
    v_place_id := p_id;
    select a.is_approved into v_public from public.recommended_attractions a
    where a.id = v_place_id and lower(btrim(a.account)) = v_owner for update;
  end if;
  if not found then
    raise exception 'recommendation_not_owned' using errcode = '42501';
  end if;
  -- Idempotent if a concurrent request already took it down.
  if v_public is not true then return; end if;

  -- Existing triggers still enforce suspension, release and review rules.
  if p_kind = 'event' then
    update public.recommended_events
      set is_approved = false, was_approved = true where id = v_event_id;
  else
    update public.recommended_attractions
      set is_approved = false, was_approved = true where id = v_place_id;
  end if;
end;
$$;

revoke all on function public.unpublish_my_recommendation(text,text,text)
  from public, anon;
grant execute on function public.unpublish_my_recommendation(text,text,text)
  to authenticated;
notify pgrst, 'reload schema';

commit;
