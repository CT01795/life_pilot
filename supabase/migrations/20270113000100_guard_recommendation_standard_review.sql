begin;

-- Retain provenance privately so stripping and restoring the material in
-- separate edits cannot bypass the same checks.
create table life_pilot_moderation.standard_review_origins (
  kind text not null check (kind in ('event','place')),
  item_id text not null,
  source text not null,
  primary key (kind,item_id)
);
alter table life_pilot_moderation.standard_review_origins enable row level security;
revoke all on life_pilot_moderation.standard_review_origins from public, anon, authenticated;

-- An editor cannot prove that a replacement description, image or sub-event
-- is original. Only a facts-only, unpublished draft may drop provenance.
-- Run before the material trigger strips remote images, so a raw cover in
-- the same update cannot be mistaken for a deliberate removal.
create function life_pilot_moderation.guard_standard_review_transition()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  prior_source text;
  restored_source text;
  has_material boolean;
begin
  if tg_op = 'DELETE' then
    delete from life_pilot_moderation.standard_review_origins
    where kind = tg_argv[0] and item_id = old.id;
    return old;
  end if;
  if public.life_pilot_recommendation_provenance(to_jsonb(new)) is not null then
    return new;
  end if;
  prior_source := public.life_pilot_recommendation_provenance(to_jsonb(old));
  has_material := coalesce(new.description, '') ~ '[^[:space:]]'
    or coalesce(new.master_graph_url, '') ~ '[^[:space:]]'
    or coalesce(new.sub_events, '[]'::jsonb) not in ('[]'::jsonb, 'null'::jsonb);

  if prior_source is not null then
    if new.is_approved is true or has_material then
      raise exception 'recommendation_standard_review_requires_clean_draft'
        using errcode = '22023';
    end if;
    insert into life_pilot_moderation.standard_review_origins(kind,item_id,source)
    values (tg_argv[0],old.id,prior_source)
    on conflict (kind,item_id) do update set source = excluded.source;
  elsif has_material then
    select o.source into restored_source
    from life_pilot_moderation.standard_review_origins o
    where o.kind = tg_argv[0] and o.item_id = old.id;
    if restored_source is not null then
      new.source := restored_source;
      new.is_approved := false;
    end if;
  end if;
  return new;
end;
$$;

create trigger launch_guard_standard_review_transition before update or delete
  on public.recommended_events for each row
  execute function life_pilot_moderation.guard_standard_review_transition('event');
create trigger launch_guard_standard_review_transition before update or delete
  on public.recommended_attractions for each row
  execute function life_pilot_moderation.guard_standard_review_transition('place');

revoke all on function life_pilot_moderation.guard_standard_review_transition()
  from public, anon, authenticated;

commit;
