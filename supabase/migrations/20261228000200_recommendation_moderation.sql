begin;

create schema life_pilot_moderation;
revoke all on schema life_pilot_moderation from public, anon, authenticated;

create table life_pilot_moderation.blocks (
  id uuid primary key default gen_random_uuid(),
  actor uuid not null references auth.users(id) on delete cascade,
  author uuid not null references auth.users(id) on delete cascade,
  label text not null,
  unique (actor, author)
);

create table life_pilot_moderation.reports (
  id uuid primary key default gen_random_uuid(),
  actor uuid references auth.users(id) on delete set null,
  kind text not null check (kind in ('event', 'place')),
  item_id text not null,
  label text not null,
  reason text not null check (reason in ('copyright', 'inappropriate')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  unique (actor, kind, item_id)
);

create table life_pilot_moderation.reuse_approvals (
  kind text not null check (kind in ('event', 'place')),
  item_id text not null,
  recorded_by uuid references auth.users(id) on delete set null,
  evidence text not null,
  credit text not null,
  fingerprint text not null,
  primary key (kind, item_id)
);

-- Client roles use the checked RPCs below. Keep direct table access denied.
alter table life_pilot_moderation.blocks enable row level security;
alter table life_pilot_moderation.reports enable row level security;
alter table life_pilot_moderation.reuse_approvals enable row level security;

revoke all on table life_pilot_moderation.blocks,
  life_pilot_moderation.reports,
  life_pilot_moderation.reuse_approvals from public, anon, authenticated;

create function public.life_pilot_recommendation_visible(
  p_kind text, p_item_id text, p_account text, p_source text, p_fingerprint text
)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(public.life_pilot_is_admin(), false) or (
    (
      (nullif(btrim(p_source), '') is null
        and lower(btrim(coalesce(p_account, ''))) not in ('', 'minavi@alumni.nccu.edu.tw'))
      or exists (
        select 1 from life_pilot_moderation.reuse_approvals r
        where r.kind = p_kind and r.item_id = p_item_id and r.fingerprint = p_fingerprint
      )
    ) and not exists (
      select 1 from life_pilot_moderation.blocks b
      join auth.users u on u.id = b.author
      where b.actor = auth.uid() and lower(btrim(u.email)) = lower(btrim(p_account))
    )
  );
$$;

revoke all on function public.life_pilot_recommendation_visible(text,text,text,text,text) from public;
grant execute on function public.life_pilot_recommendation_visible(text,text,text,text,text)
  to anon, authenticated, service_role;

-- Existing Facebook imports could have a link and a full pasted post but
-- no source tag. Ordinary links with factual details can still be published.
create function public.life_pilot_recommendation_provenance(p_row jsonb)
returns text language sql immutable set search_path = ''
as $$
  select coalesce(
    nullif(btrim(p_row->>'source'), ''),
    case when btrim(p_row->>'master_url') ~*
        '^https?://([a-z0-9-]+[.])*(facebook[.]com|fb[.]watch|fb[.]com)([:/?#]|$)'
      and (
        nullif(btrim(p_row->>'description'), '') is not null
        or nullif(btrim(p_row->>'master_graph_url'), '') is not null
        or (jsonb_typeof(p_row->'sub_events') = 'array' and p_row->'sub_events' <> '[]')
      ) then 'facebook.com' end
  );
$$;

create function public.life_pilot_recommendation_fingerprint(p_row jsonb)
returns text language sql immutable set search_path = ''
as $$
  select md5(jsonb_build_array(
    p_row->'account', p_row->'source', p_row->'name', p_row->'description',
    p_row->'master_url', p_row->'master_graph_url', p_row->'sub_events'
  )::text);
$$;

alter table public.recommended_events add column launch_reuse_credit text;
alter table public.recommended_attractions add column launch_reuse_credit text;

create function public.admin_set_recommendation_reuse_permission(
  p_kind text, p_item_id text, p_evidence text, p_credit text
)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  target text := case p_kind when 'event' then 'recommended_events'
                            when 'place' then 'recommended_attractions' end;
  item jsonb;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if target is null then
    raise exception 'invalid_recommendation_kind' using errcode = '22023';
  end if;
  execute format('select to_jsonb(r) from public.%I r where id::text = $1 for update', target)
    into item using p_item_id;
  if item is null then
    raise exception 'recommendation_unavailable' using errcode = '22023';
  end if;
  if p_evidence is null and p_credit is null then
    delete from life_pilot_moderation.reuse_approvals
    where kind = p_kind and item_id = p_item_id;
    execute format('update public.%I set launch_reuse_credit = null where id::text = $1', target)
      using p_item_id;
    return;
  end if;
  if length(btrim(coalesce(p_evidence, ''))) not between 1 and 2000
     or length(btrim(coalesce(p_credit, ''))) not between 1 and 500 then
    raise exception 'reuse_evidence_and_credit_required' using errcode = '22023';
  end if;
  insert into life_pilot_moderation.reuse_approvals
    (kind, item_id, recorded_by, evidence, credit, fingerprint)
  values (p_kind, p_item_id, auth.uid(), btrim(p_evidence), btrim(p_credit),
          public.life_pilot_recommendation_fingerprint(item))
  on conflict (kind, item_id) do update
  set recorded_by = excluded.recorded_by, evidence = excluded.evidence,
      credit = excluded.credit, fingerprint = excluded.fingerprint;
  execute format('update public.%I set launch_reuse_credit = $2 where id::text = $1', target)
    using p_item_id, btrim(p_credit);
end;
$$;

-- Keep the displayed credit from being changed through normal client edits.
create function life_pilot_moderation.keep_reuse_credit()
returns trigger language plpgsql set search_path = ''
as $$
begin
  if public.life_pilot_is_admin() is not true then
    new.launch_reuse_credit := case when tg_op = 'UPDATE' then old.launch_reuse_credit end;
  end if;
  return new;
end;
$$;

do $migration$
declare
  relation text;
  reader regprocedure;
begin
  foreach relation in array array['recommended_events', 'recommended_attractions'] loop
    execute format(
      'create policy launch_recommendation_visibility on public.%I as restrictive
       for select to anon, authenticated
       using (public.life_pilot_recommendation_visible(%L, id::text, account,
          public.life_pilot_recommendation_provenance(to_jsonb(%I)),
          public.life_pilot_recommendation_fingerprint(to_jsonb(%I))))',
       relation, case relation when 'recommended_events' then 'event' else 'place' end, relation, relation
    );
    execute format(
      'create trigger launch_keep_reuse_credit before insert or update on public.%I
       for each row execute function life_pilot_moderation.keep_reuse_credit()', relation
    );
  end loop;

  -- Public discovery queries must run with the caller's RLS. Their existing
  -- predicates still determine ownership, approval, and publication status.
  for reader in
    select p.oid::regprocedure from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prokind = 'f'
    and p.proname in (
      'get_filtered_recommended_events', 'get_filtered_recommended_attractions',
      'get_home_recommended_events', 'get_home_recommended_places',
      'get_home_recommendation_cards', 'get_home_recommendation_city_counts',
      'get_home_recommendation_description'
    )
  loop
    execute format('alter function %s security invoker', reader);
  end loop;

  -- Older clients cannot create a new import or refresh on behalf of the system.
  foreach relation in array array['recommended_event_url', 'recommended_events_deleted'] loop
    if to_regclass('public.' || relation) is not null then
      execute format(
        'create policy launch_import_administrators_only on public.%I as restrictive
         for all to anon, authenticated
         using (auth.uid() is not null and (select public.life_pilot_is_admin()) is true)
         with check (auth.uid() is not null and (select public.life_pilot_is_admin()) is true)', relation
      );
    end if;
  end loop;
end
$migration$;

create function public.submit_recommendation_moderation(
  p_kind text, p_item_id text, p_action text
)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  item record;
  request_actor uuid := auth.uid();
  author_id uuid;
begin
  if request_actor is null or p_action is null or
     p_action not in ('copyright','inappropriate','block') then
    raise exception 'invalid_moderation_request' using errcode = '42501';
  end if;

  if p_kind = 'event' then
    select r.account, public.life_pilot_recommendation_provenance(to_jsonb(r)) source,
      r.name, public.life_pilot_recommendation_fingerprint(to_jsonb(r)) fingerprint into item from public.recommended_events r
    where id::text = p_item_id and is_approved is true;
  elsif p_kind = 'place' then
    select r.account, public.life_pilot_recommendation_provenance(to_jsonb(r)) source,
      r.name, public.life_pilot_recommendation_fingerprint(to_jsonb(r)) fingerprint into item from public.recommended_attractions r
    where id::text = p_item_id and is_approved is true;
  else
    raise exception 'invalid_recommendation_kind' using errcode = '22023';
  end if;

  if not found or not public.life_pilot_recommendation_visible(p_kind, p_item_id, item.account, item.source, item.fingerprint)
     or lower(btrim(item.account)) = lower(btrim(auth.jwt()->>'email')) then
    raise exception 'recommendation_unavailable' using errcode = '42501';
  end if;

  if p_action = 'block' then
    select u.id into author_id from auth.users u where lower(btrim(u.email)) = lower(btrim(item.account));
    if author_id is null or author_id = request_actor then
      raise exception 'recommendation_author_unavailable' using errcode = '42501';
    end if;
    insert into life_pilot_moderation.blocks (actor, author, label)
    values (request_actor, author_id, left(coalesce(item.name, ''), 200))
    on conflict do nothing;
  else
    if (select count(*) from life_pilot_moderation.reports r
        where r.actor = request_actor and created_at > now() - interval '1 day') >= 20 then
      raise exception 'report_limit_reached' using errcode = '22023';
    end if;
    insert into life_pilot_moderation.reports (actor, kind, item_id, label, reason)
    values (request_actor, p_kind, p_item_id, left(coalesce(item.name, ''), 200), p_action)
    on conflict do nothing;
  end if;
end;
$$;

create function public.list_my_recommendation_blocks()
returns table(id uuid, label text) language sql stable security definer set search_path = ''
as $$
  select b.id, b.label from life_pilot_moderation.blocks b where b.actor = auth.uid()
  order by b.label, b.id;
$$;

create function public.remove_my_recommendation_block(p_id uuid)
returns void language sql security definer set search_path = ''
as $$
  delete from life_pilot_moderation.blocks where actor = auth.uid() and id = p_id;
$$;

create function public.admin_list_recommendation_reports()
returns table(id uuid, label text, reason text, item_id text, kind text)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  return query select r.id, r.label, r.reason, r.item_id, r.kind
  from life_pilot_moderation.reports r where r.reviewed_at is null
  order by r.created_at, r.id limit 100;
end;
$$;

create function public.admin_resolve_recommendation_report(p_id uuid, p_unpublish boolean)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  item record;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind, r.item_id into item from life_pilot_moderation.reports r
  where r.id = p_id and r.reviewed_at is null for update;
  if not found then return; end if;
  if p_unpublish is true then
    if item.kind = 'event' then
      update public.recommended_events set is_approved = false where id::text = item.item_id;
    else
      update public.recommended_attractions set is_approved = false where id::text = item.item_id;
    end if;
    update life_pilot_moderation.reports r set reviewed_at = now()
    where r.kind = item.kind and r.item_id = item.item_id and r.reviewed_at is null;
  else
    update life_pilot_moderation.reports set reviewed_at = now() where id = p_id;
  end if;
end;
$$;

revoke all on function public.admin_set_recommendation_reuse_permission(text,text,text,text),
  public.submit_recommendation_moderation(text,text,text),
  public.list_my_recommendation_blocks(), public.remove_my_recommendation_block(uuid),
  public.admin_list_recommendation_reports(),
  public.admin_resolve_recommendation_report(uuid,boolean) from public, anon;

grant execute on function public.admin_set_recommendation_reuse_permission(text,text,text,text),
  public.submit_recommendation_moderation(text,text,text),
  public.list_my_recommendation_blocks(), public.remove_my_recommendation_block(uuid),
  public.admin_list_recommendation_reports(),
  public.admin_resolve_recommendation_report(uuid,boolean) to authenticated;

create or replace function public.get_home_recommendation_cards(
  p_event_city text,
  p_place_city text,
  p_limit integer default 5
)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'events', case when p_event_city is null then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', event_row.id,
        'name', event_row.name,
        'start_date', event_row.start_date,
        'end_date', event_row.end_date,
        'start_time', event_row.start_time,
        'end_time', event_row.end_time,
        'country', event_row.country,
        'city', event_row.city,
        'location', event_row.location,
        'type', event_row.type,
        'is_free', event_row.is_free,
        'master_url', event_row.master_url,
        'launch_reuse_credit', (select r.launch_reuse_credit
          from public.recommended_events r where r.id::text = event_row.id::text)
      ) order by event_row.ordinality)
      from public.get_home_recommended_events(
        p_event_city,
        least(greatest(coalesce(p_limit, 5), 1), 50)
      ) with ordinality event_row
    ), '[]'::jsonb) end,
    'places', case when p_place_city is null then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', place_row.id,
        'name', place_row.name,
        'start_date', place_row.start_date,
        'end_date', place_row.end_date,
        'start_time', place_row.start_time,
        'end_time', place_row.end_time,
        'country', place_row.country,
        'city', place_row.city,
        'location', place_row.location,
        'type', place_row.type,
        'is_free', place_row.is_free,
        'master_url', place_row.master_url,
        'launch_reuse_credit', (select r.launch_reuse_credit
          from public.recommended_attractions r where r.id::text = place_row.id::text)
      ) order by place_row.ordinality)
      from public.get_home_recommended_places(
        p_place_city,
        least(greatest(coalesce(p_limit, 5), 1), 50)
      ) with ordinality place_row
    ), '[]'::jsonb) end
  );
$$;

notify pgrst, 'reload schema';
commit;
