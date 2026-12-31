begin;

-- The dataset lists one JSON resource, not other feeds or URL variants.
alter table life_pilot_moderation.approved_import_sources
  add column exact_url_only boolean not null default false
    check (not exact_url_only or allowed_queries is null);

create or replace function life_pilot_moderation.import_source_allowed(p_url text)
returns boolean language sql stable set search_path = ''
as $$
  select coalesce(p_url !~ '[[:cntrl:]#\\]', false) and (
    exists (
      select from life_pilot_moderation.approved_import_sources s
      where s.endpoint = split_part(p_url, '?', 1) and s.enabled
        and (s.expires_at is null or s.expires_at > now())
        and (not s.exact_url_only or p_url = s.endpoint)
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
        and not exists (
          select from life_pilot_moderation.approved_import_sources v
          where v.endpoint = s.endpoint
        )
    )
  );
$$;

insert into life_pilot_moderation.approved_import_sources
  (endpoint, acquisition_evidence, exact_url_only, enabled)
values (
  'https://cultureexpress.taipei/OpenData/Event/C000003',
  '臺北市政府文化局「文化快遞資訊」：政府資料開放平臺資料集 151940 (https://data.gov.tw/dataset/151940) 直接列出本 JSON 資源，採政府資料開放授權條款第 1 版 (https://data.gov.tw/license)，利用時須註明出處。此處僅核准自動取得與暫存現行待審事實欄位，不授予個別素材公開使用權。',
  true,
  true
);

delete from life_pilot_moderation.provisional_import_sources
where endpoint = 'https://cultureexpress.taipei/OpenData/Event/C000003';

notify pgrst, 'reload schema';
commit;
