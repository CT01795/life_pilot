begin;

-- The visibility policy already hides unverified imports from readers.
-- Keep the stored publication status in agreement with that policy.
create function life_pilot_moderation.has_current_reuse_approval(
  p_kind text, p_row jsonb
) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from life_pilot_moderation.reuse_approvals a
    where a.kind = p_kind and a.item_id = p_row->>'id'
      and a.fingerprint = public.life_pilot_recommendation_fingerprint(p_row)
  );
$$;

create function life_pilot_moderation.enforce_reuse_before_publication()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if new.is_approved is true
     and public.life_pilot_recommendation_provenance(to_jsonb(new)) is not null
     and not life_pilot_moderation.has_current_reuse_approval(tg_argv[0], to_jsonb(new)) then
    if tg_op = 'UPDATE' then
      if old.is_approved is not true then
        raise exception 'recommendation_reuse_approval_required' using errcode = '22023';
      end if;
    end if;
    -- Imports, edits and revocations stay saved but unpublished.
    new.is_approved := false;
  end if;
  return new;
end;
$$;

revoke all on function life_pilot_moderation.has_current_reuse_approval(text,jsonb),
  life_pilot_moderation.enforce_reuse_before_publication()
  from public, anon, authenticated;

-- Run after the existing posting-review trigger has normalized provenance.
create trigger launch_verify_reuse_before_publication before insert or update
  on public.recommended_events for each row
  execute function life_pilot_moderation.enforce_reuse_before_publication('event');
create trigger launch_verify_reuse_before_publication before insert or update
  on public.recommended_attractions for each row
  execute function life_pilot_moderation.enforce_reuse_before_publication('place');

update public.recommended_events e set is_approved = false
where e.is_approved is true
  and public.life_pilot_recommendation_provenance(to_jsonb(e)) is not null
  and not life_pilot_moderation.has_current_reuse_approval('event', to_jsonb(e));

update public.recommended_attractions e set is_approved = false
where e.is_approved is true
  and public.life_pilot_recommendation_provenance(to_jsonb(e)) is not null
  and not life_pilot_moderation.has_current_reuse_approval('place', to_jsonb(e));

commit;
