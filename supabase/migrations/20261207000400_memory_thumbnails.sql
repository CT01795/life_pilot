begin;

alter table public.memory_trace add column if not exists thumbnail_base64 text
  check (length(thumbnail_base64) <= 65536);

-- Keep search, authorization and pagination in the existing compact query.
create or replace function public.get_my_memory_browser_thumbnail_page(
  p_expected_email text, p_terms jsonb, p_labels jsonb, p_from date, p_to date,
  p_city text, p_limit integer, p_offset integer
)
returns jsonb language plpgsql stable security invoker set search_path = '' as $$
declare
  result jsonb := public.get_my_memory_browser_summary_page(
    p_expected_email, p_terms, p_labels, p_from, p_to, p_city, p_limit, p_offset
  );
  projected jsonb;
begin
  select coalesce(jsonb_agg(
    case when nullif(m.thumbnail_base64, '') is not null
      then jsonb_set(item.value, '{master_graph_url}', to_jsonb(m.thumbnail_base64))
      else item.value end order by item.ordinal
  ), '[]'::jsonb)
  into projected
  from jsonb_array_elements(result->'events') with ordinality item(value, ordinal)
  left join public.memory_trace m
    on m.id = (item.value->>'id')::uuid
    and lower(trim(m.account)) = public.life_pilot_user_email();
  return jsonb_set(result, '{events}', projected);
end;
$$;

create or replace function public.backfill_my_memory_thumbnail(
  p_expected_email text, p_id uuid, p_original_sha256 text, p_thumbnail text
)
returns boolean language plpgsql volatile security invoker set search_path = '' as $$
declare
  v_email text := public.life_pilot_user_email();
begin
  if auth.uid() is null or nullif(v_email, '') is null
    or v_email is distinct from lower(trim(p_expected_email)) then
    raise exception 'account_changed' using errcode = '42501';
  end if;
  if nullif(p_thumbnail, '') is null or length(p_thumbnail) > 65536
    or p_thumbnail !~ '^(iVBORw0KGgo|/9j/)[A-Za-z0-9+/=]+$' then
    raise exception 'invalid_memory_thumbnail' using errcode = '22023';
  end if;
  update public.memory_trace m set thumbnail_base64 = p_thumbnail
  where m.id = p_id and lower(trim(m.account)) = v_email
    and nullif(m.thumbnail_base64, '') is null
    and encode(sha256(convert_to(m.master_graph_url, 'UTF8')), 'hex') = p_original_sha256;
  return found;
end;
$$;

revoke all on function public.get_my_memory_browser_thumbnail_page(text,jsonb,jsonb,date,date,text,integer,integer)
  from public, anon;
grant execute on function public.get_my_memory_browser_thumbnail_page(text,jsonb,jsonb,date,date,text,integer,integer)
  to authenticated, service_role;
revoke all on function public.backfill_my_memory_thumbnail(text,uuid,text,text)
  from public, anon;
grant execute on function public.backfill_my_memory_thumbnail(text,uuid,text,text)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
