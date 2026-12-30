begin;

-- Unverified operational exceptions, not evidence of acquisition or reuse
-- permission. They remain enabled until manually disabled. Deliberately
-- separate them from the verified source registry.
create table life_pilot_moderation.provisional_import_sources (
  endpoint text primary key check (endpoint ~ '^https://[a-z0-9.-]+/[^?#[:space:]\\]*$'),
  status text not null default 'acquisition_unverified'
    check (status = 'acquisition_unverified'),
  review_note text not null check (length(btrim(review_note)) > 0),
  exact_urls text[] not null check (cardinality(exact_urls) > 0),
  enabled boolean not null default false,
  activated_at timestamptz not null default now()
);
alter table life_pilot_moderation.provisional_import_sources enable row level security;
revoke all on table life_pilot_moderation.provisional_import_sources from public, anon, authenticated;

insert into life_pilot_moderation.provisional_import_sources
  (endpoint, exact_urls, review_note, enabled)
values
  ('https://strolltimes.com/events-data.csv',
    array['https://strolltimes.com/events-data.csv'],
    'No explicit automated retrieval and staging permission located for the CSV.', true),
  ('https://strolltimes.com/weekend.json',
    array['https://strolltimes.com/weekend.json'],
    'No explicit permission located; linked article URLs are outside this exception.', true),
  ('https://www.accupass.com/search',
    array['https://www.accupass.com/search?p=free&q=活動&s=latest&t=none',
      'https://www.accupass.com/search?p=free&q=%E6%B4%BB%E5%8B%95&s=latest&t=none'],
    'Organizer posting rules do not establish permission for automated search-page retrieval.', true),
  ('https://www.paperwindmill.com.tw/zh-tw/paper/schedule',
    array['https://www.paperwindmill.com.tw/zh-tw/paper/schedule?page=1',
      'https://www.paperwindmill.com.tw/zh-tw/paper/schedule?page=2'],
    'The privacy notice does not establish permission to retrieve and stage schedule data.', true),
  ('https://www.ntpc.gov.tw/ch/home.jsp',
    array['https://www.ntpc.gov.tw/ch/home.jsp'],
    'The existing client posts only the activity list selector; the website statement does not establish the rights of every item.', true),
  ('https://cultureexpress.taipei/OpenData/Event/C000003',
    array['https://cultureexpress.taipei/OpenData/Event/C000003'],
    'The copyright notice distinguishes city-owned works from third-party material; exact feed terms remain unverified.', true);

create or replace function life_pilot_moderation.import_source_allowed(p_url text)
returns boolean language sql stable set search_path = ''
as $$
  select coalesce(p_url !~ '[[:cntrl:]#\\]', false) and (
    exists (
      select from life_pilot_moderation.approved_import_sources s
      where s.endpoint = split_part(p_url, '?', 1) and s.enabled
        and (s.expires_at is null or s.expires_at > now())
        and (s.allowed_queries is null or (
          strpos(p_url, '?') > 0
          and substr(p_url, strpos(p_url, '?') + 1) = any(s.allowed_queries)
        ))
    )
    or exists (
      select from life_pilot_moderation.provisional_import_sources s
      where s.endpoint = split_part(p_url, '?', 1)
        and p_url = any(s.exact_urls) and s.enabled
        and s.activated_at <= now()
        -- If admitted to the verified registry, its decision is authoritative,
        -- including an explicit disable or expiry.
        and not exists (
          select from life_pilot_moderation.approved_import_sources v
          where v.endpoint = s.endpoint
        )
    )
  );
$$;

-- Publication eligibility is still determined by the existing item-specific
-- reuse approval and moderator review. This list never authorizes publication.
notify pgrst, 'reload schema';
commit;
