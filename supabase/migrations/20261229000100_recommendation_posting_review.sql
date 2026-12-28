begin;

-- Preserve the existing safeguard for old Facebook or system imports.
-- Future manual submissions use the source field only when actually imported.
alter table public.recommended_events add column launch_preexisting_recommendation boolean not null default true;
alter table public.recommended_events alter column launch_preexisting_recommendation set default false;
alter table public.recommended_attractions add column launch_preexisting_recommendation boolean not null default true;
alter table public.recommended_attractions alter column launch_preexisting_recommendation set default false;

create or replace function public.life_pilot_recommendation_provenance(p_row jsonb)
returns text language sql immutable set search_path = ''
as $$
  select coalesce(
    nullif(btrim(p_row->>'source'), ''),
    case when coalesce(p_row->>'launch_preexisting_recommendation','true') = 'true' then
      case
        when lower(btrim(p_row->>'account')) = 'minavi@alumni.nccu.edu.tw' then 'legacy_system'
        when btrim(p_row->>'master_url') ~*
          '^https?://([a-z0-9-]+[.])*(facebook[.]com|fb[.]watch|fb[.]com)([:/?#]|$)'
          and (nullif(btrim(p_row->>'description'), '') is not null
            or nullif(btrim(p_row->>'master_graph_url'), '') is not null
            or (jsonb_typeof(p_row->'sub_events') = 'array' and p_row->'sub_events' <> '[]'))
        then 'facebook.com'
      end
    end
  );
$$;

create or replace function public.life_pilot_recommendation_visible(
  p_kind text, p_item_id text, p_account text, p_source text, p_fingerprint text
)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(public.life_pilot_is_admin(), false) or (
    (
      (nullif(btrim(p_source), '') is null
        and lower(btrim(coalesce(p_account, ''))) <> '')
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

create table life_pilot_moderation.posting_suspensions (
  author uuid primary key references auth.users(id) on delete cascade,
  suspended_at timestamptz not null default now(),
  suspended_by uuid references auth.users(id) on delete set null
);
alter table life_pilot_moderation.posting_suspensions enable row level security;
revoke all on table life_pilot_moderation.posting_suspensions from public, anon, authenticated;

create function life_pilot_moderation.enforce_posting_review()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  item_kind text := tg_argv[0];
begin
  if tg_op = 'INSERT' then
    new.launch_preexisting_recommendation := false;
  elsif public.life_pilot_is_admin() is not true then
    new.launch_preexisting_recommendation := old.launch_preexisting_recommendation;
    if public.life_pilot_recommendation_provenance(to_jsonb(old)) is not null then
      new.source := public.life_pilot_recommendation_provenance(to_jsonb(old));
    end if;
  elsif new.launch_preexisting_recommendation is false and new.source is null
       and new.is_approved is not true then
    new.launch_reuse_credit := null;
    delete from life_pilot_moderation.reuse_approvals where kind = item_kind and item_id = new.id;
  else
    new.launch_preexisting_recommendation := old.launch_preexisting_recommendation;
  end if;
  if exists (
    select 1 from life_pilot_moderation.posting_suspensions s
    join auth.users u on u.id = s.author
    where lower(btrim(u.email)) = lower(btrim(new.account))
      and (tg_op = 'INSERT' or new.is_approved is true or s.author = auth.uid())
  ) then
    raise exception 'recommendation_posting_suspended' using errcode = '42501';
  end if;

  if tg_op = 'UPDATE' and new.is_approved is true and old.is_approved is not true
     and exists (
       select 1 from life_pilot_moderation.reports r
       where r.kind = item_kind and r.item_id = new.id and r.reviewed_at is null
     ) then
    raise exception 'recommendation_report_requires_review' using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger launch_enforce_posting_review before insert or update
  on public.recommended_events for each row
  execute function life_pilot_moderation.enforce_posting_review('event');
create trigger launch_enforce_posting_review before insert or update
  on public.recommended_attractions for each row
  execute function life_pilot_moderation.enforce_posting_review('place');

create or replace function public.submit_recommendation_moderation(
  p_kind text, p_item_id text, p_action text
)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  item record;
  request_actor uuid := auth.uid();
  author_id uuid;
  report_id uuid;
begin
  if request_actor is null or p_action is null or
     p_action not in ('copyright','inappropriate','block') then
    raise exception 'invalid_moderation_request' using errcode = '42501';
  end if;

  if p_kind = 'event' then
    select r.account, public.life_pilot_recommendation_provenance(to_jsonb(r)) source,
      r.name, public.life_pilot_recommendation_fingerprint(to_jsonb(r)) fingerprint into item from public.recommended_events r
    where id::text = p_item_id and is_approved is true for update;
  elsif p_kind = 'place' then
    select r.account, public.life_pilot_recommendation_provenance(to_jsonb(r)) source,
      r.name, public.life_pilot_recommendation_fingerprint(to_jsonb(r)) fingerprint into item from public.recommended_attractions r
    where id::text = p_item_id and is_approved is true for update;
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
    on conflict do nothing
    returning id into report_id;
    if report_id is null then
      raise exception 'recommendation_already_reported' using errcode = '22023';
    end if;
    if p_kind = 'event' then
      update public.recommended_events set is_approved = false where id = p_item_id;
    else
      update public.recommended_attractions set is_approved = false where id = p_item_id;
    end if;
  end if;
end;
$$;

-- Pending reports that predate this migration require the same review.
update public.recommended_events e set is_approved = false
where e.is_approved is true and exists (
  select from life_pilot_moderation.reports r where r.kind = 'event'
  and r.item_id = e.id and r.reviewed_at is null
);
update public.recommended_attractions e set is_approved = false
where e.is_approved is true and exists (
  select from life_pilot_moderation.reports r where r.kind = 'place'
  and r.item_id = e.id and r.reviewed_at is null
);

create function public.admin_recommendation_report_detail(p_id uuid)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare
  item record;
  submission jsonb;
  author_id uuid;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind, r.item_id into item from life_pilot_moderation.reports r where r.id = p_id;
  if not found then return null; end if;
  if item.kind = 'event' then
    select to_jsonb(e) into submission from public.recommended_events e where e.id = item.item_id;
  else
    select to_jsonb(e) into submission from public.recommended_attractions e where e.id = item.item_id;
  end if;
  if submission is null then return null; end if;
  select id into author_id from auth.users
  where lower(btrim(email)) = lower(btrim(submission->>'account'));
  return jsonb_build_object('name', submission->'name', 'description', submission->'description',
    'account', submission->'account', 'url', submission->'master_url',
    'cover', submission->'master_graph_url', 'sub_events', submission->'sub_events',
    'author_id', author_id, 'suspended', exists (
      select from life_pilot_moderation.posting_suspensions s where s.author = author_id
    ));
end;
$$;

create function public.admin_list_recommendation_posting_suspensions()
returns table(id uuid, label text) language plpgsql stable security definer set search_path = ''
as $$
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  return query select s.author, coalesce(u.email, '')::text
    from life_pilot_moderation.posting_suspensions s join auth.users u on u.id = s.author
    order by s.suspended_at desc, s.author;
end;
$$;

create function public.admin_set_recommendation_posting_suspension(p_author uuid, p_suspended boolean)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  if not exists(select from auth.users where id = p_author) then
    raise exception 'recommendation_author_unavailable' using errcode = '22023';
  end if;
  if p_suspended then
    insert into life_pilot_moderation.posting_suspensions(author,suspended_by)
    values(p_author,auth.uid()) on conflict do nothing;
  else
    delete from life_pilot_moderation.posting_suspensions where author = p_author;
  end if;
end;
$$;

create or replace function public.admin_resolve_recommendation_report(p_id uuid, p_unpublish boolean)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  item record;
  relation text;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind, r.item_id into item from life_pilot_moderation.reports r
  where r.id = p_id and r.reviewed_at is null;
  if not found then return; end if;
  relation := case item.kind when 'event' then 'recommended_events' else 'recommended_attractions' end;
  execute format('select 1 from public.%I where id = $1 for update', relation) using item.item_id;
  if not exists(select from life_pilot_moderation.reports where id = p_id and reviewed_at is null) then
    return;
  end if;
  if p_unpublish then
    execute format('update public.%I set is_approved = false where id = $1', relation) using item.item_id;
    update life_pilot_moderation.reports r set reviewed_at = now()
    where r.kind = item.kind and r.item_id = item.item_id and r.reviewed_at is null;
  else
    update life_pilot_moderation.reports set reviewed_at = now() where id = p_id;
  end if;
end;
$$;

create function public.admin_republish_reported_recommendation(p_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  item record;
  relation text;
  current_item jsonb;
begin
  if auth.uid() is null or public.life_pilot_is_admin() is not true then
    raise exception 'administrator_required' using errcode = '42501';
  end if;
  select r.kind, r.item_id into item from life_pilot_moderation.reports r
  where r.id = p_id and r.reviewed_at is null;
  if not found then raise exception 'recommendation_report_unavailable' using errcode = '22023'; end if;
  relation := case item.kind when 'event' then 'recommended_events' else 'recommended_attractions' end;
  execute format('select to_jsonb(e) from public.%I e where id = $1 for update',relation)
    into current_item using item.item_id;
  if current_item is null then raise exception 'recommendation_unavailable' using errcode = '22023'; end if;
  if not exists(select from life_pilot_moderation.reports where id = p_id and reviewed_at is null) then
    raise exception 'recommendation_report_unavailable' using errcode = '22023';
  end if;
  update life_pilot_moderation.reports r set reviewed_at = now()
    where r.kind = item.kind and r.item_id = item.item_id and r.reviewed_at is null;
  execute format('update public.%I set is_approved = true where id = $1',relation) using item.item_id;
end;
$$;

revoke all on function public.admin_recommendation_report_detail(uuid),
  public.admin_list_recommendation_posting_suspensions(),
  public.admin_set_recommendation_posting_suspension(uuid,boolean),
  public.admin_republish_reported_recommendation(uuid) from public, anon;
grant execute on function public.admin_recommendation_report_detail(uuid),
  public.admin_list_recommendation_posting_suspensions(),
  public.admin_set_recommendation_posting_suspension(uuid,boolean),
  public.admin_republish_reported_recommendation(uuid) to authenticated;

notify pgrst, 'reload schema';
commit;
