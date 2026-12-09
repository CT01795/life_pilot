begin;

-- Preview when no token is supplied. Applying recomputes exactly the same
-- plan and locks its rows; any change rejects the entire transaction.
create or replace function public.my_personal_date_cleanup_v2(
  p_before date, p_timezone text, p_modules text[], p_confirmed_token text default null
) returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_owner uuid := auth.uid();
  v_email text := public.life_pilot_user_email();
  v_before timestamptz;
  v_modules text[];
  v_table text;
  v_account text;
  v_type text;
  v_currency text;
  v_where text;
  v_lock text;
  v_rows jsonb;
  v_ids jsonb;
  v_groups jsonb;
  v_plan jsonb := '{}'::jsonb;
  v_fingerprints jsonb := '{}'::jsonb;
  v_part jsonb;
  v_group jsonb;
  v_marker constant text := '__life_pilot_monthly_archive_v1__';
  v_token text;
  v_changed_modules text[] := '{}';
  v_module text;
  v_reclaimed bigint := 0;
  v_monthly bigint := 0;
  v_changed bigint;
begin
  if v_owner is null or nullif(v_email, '') is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_before is null or p_timezone is null or length(p_timezone) > 80
     or p_before > (now() at time zone p_timezone)::date then
    raise exception 'invalid_personal_cleanup_date' using errcode = '22023';
  end if;
  if p_modules is null or cardinality(p_modules) not between 1 and 5 or exists(
    select 1 from unnest(p_modules) m(module)
    where module is null or module not in ('calendar', 'memories', 'games', 'accounting', 'points')
  ) then
    raise exception 'invalid_personal_cleanup_modules' using errcode = '22023';
  end if;
  select array_agg(distinct module order by module) into v_modules from unnest(p_modules) m(module);
  if cardinality(v_modules) <> cardinality(p_modules) then
    raise exception 'invalid_personal_cleanup_modules' using errcode = '22023';
  end if;
  v_before := p_before::timestamp at time zone p_timezone;
  v_lock := case when p_confirmed_token is null then '' else ' for update of d' end;
  if p_confirmed_token is not null then
    perform pg_advisory_xact_lock(hashtextextended('personal_date_cleanup:' || v_owner::text, 0));
  end if;

  foreach v_table in array array[
    'calendar_events', 'memory_trace', 'game_user', 'game_grammar_user',
    'game_sentence_user', 'game_speaking_user', 'game_social_user',
    'game_translation_user', 'game_word_search_user'
  ] loop
    if not ((case v_table when 'calendar_events' then 'calendar'
      when 'memory_trace' then 'memories' else 'games' end) = any(v_modules)) then
      continue;
    end if;
    v_where := case when v_table in ('calendar_events', 'memory_trace')
      then 'lower(trim(d.account)) = $2 and
        case when pg_typeof(d.start_date) = ''timestamp with time zone''::regtype
          then (coalesce(d.end_date, d.start_date)::timestamptz at time zone $5)::date
          else coalesce(d.end_date, d.start_date)::date end < $4'
      else 'd.owner_id = $3 and d.created_at < $1' end;
    execute format(
      'select coalesce(jsonb_agg(to_jsonb(r.id) order by r.id), ''[]''::jsonb),
              coalesce(jsonb_agg(jsonb_build_array(r.id, r.version) order by r.id), ''[]''::jsonb)
       from (select d.id::text id, d.xmin::text as version
             from public.%I d where %s%s) r',
      v_table, v_where, v_lock
    ) into v_ids, v_rows using v_before, v_email, v_owner, p_before, p_timezone;
    v_fingerprints := v_fingerprints || jsonb_build_object(v_table, md5(v_rows::text));
    v_plan := v_plan || jsonb_build_object(v_table, jsonb_build_object('delete', v_ids));
    if jsonb_array_length(v_ids) > 0 then
      v_module := case v_table when 'calendar_events' then 'calendar'
        when 'memory_trace' then 'memories' else 'games' end;
      if not (v_module = any(v_changed_modules)) then
        v_changed_modules := array_append(v_changed_modules, v_module);
      end if;
    end if;
    v_reclaimed := v_reclaimed + jsonb_array_length(v_ids);
  end loop;

  foreach v_table in array array['accounting_detail', 'point_record_detail'] loop
    if not ((case v_table when 'accounting_detail' then 'accounting'
      else 'points' end) = any(v_modules)) then
      continue;
    end if;
    v_account := case when v_table = 'accounting_detail'
      then 'accounting_account' else 'point_record_account' end;
    v_type := case when v_table = 'accounting_detail' then 'balance' else 'points' end;
    v_currency := case when v_table = 'accounting_detail'
      then 'd.currency::text' else 'null::text' end;
    execute format($query$
      with eligible as materialized (
        select d.id::text id, d.xmin::text as version, d.account_id,
          (%3$s) as currency, date_trunc('month', d.date at time zone $4)::date as month,
          d.value, coalesce(d.primary_category = 'reserved' and d."group" = $5, false) as archived
        from public.%1$I d join public.%2$I a on a.id = d.account_id
        where lower(trim(a.created_by)) = $2 and d.type = $3 and d.date < $1
          and d.value::text not in ('NaN', 'Infinity', '-Infinity')
          and (d.primary_category is distinct from 'reserved' or d."group" = $5)
        %4$s
      ), monthly as (
        select to_char(month, 'YYYY-MM') label, month, sum(value) total,
          array_agg(id order by archived desc, id) ids
        from eligible group by account_id, currency, month
        having bool_or(not archived)
      )
      select coalesce((select jsonb_agg(jsonb_build_object(
               'id', ids[1], 'delete', ids[2:cardinality(ids)], 'month', month,
               'label', label, 'value', total) order by ids[1]) from monthly), '[]'::jsonb),
             coalesce((select jsonb_agg(jsonb_build_array(id, version) order by id)
               from eligible where id in (select unnest(ids) from monthly)), '[]'::jsonb)
    $query$, v_table, v_account, v_currency, v_lock)
      into v_groups, v_rows using v_before, v_email, v_type, p_timezone, v_marker;
    v_fingerprints := v_fingerprints || jsonb_build_object(v_table, md5(v_rows::text));
    v_plan := v_plan || jsonb_build_object(v_table, jsonb_build_object('monthly', v_groups));
    if jsonb_array_length(v_groups) > 0 then
      v_changed_modules := array_append(v_changed_modules, case v_table
        when 'accounting_detail' then 'accounting' else 'points' end);
    end if;
    v_monthly := v_monthly + jsonb_array_length(v_groups);
    for v_group in select value from jsonb_array_elements(v_groups) loop
      v_reclaimed := v_reclaimed + jsonb_array_length(v_group->'delete');
    end loop;
  end loop;

  v_token := md5(jsonb_build_array(v_owner, p_before, p_timezone, v_modules, v_fingerprints)::text);
  if p_confirmed_token is not null then
    if p_confirmed_token is distinct from v_token then
      raise exception 'personal_date_cleanup_preview_changed' using errcode = '40001';
    end if;
    for v_table, v_part in select key, value from jsonb_each(v_plan) loop
      if v_part ? 'monthly' then
        for v_group in select value from jsonb_array_elements(v_part->'monthly') loop
          execute format(
            'update public.%I set value = $1, date = $2, description = $3,
              primary_category = ''reserved'', "group" = $4, event_id = null
             where id::text = $5', v_table
          ) using (v_group->>'value')::numeric,
            ((v_group->>'month')::date::timestamp at time zone p_timezone),
            v_group->>'label', v_marker, v_group->>'id';
          get diagnostics v_changed = row_count;
          if v_changed <> 1 then
            raise exception 'personal_date_cleanup_write_incomplete' using errcode = '42501';
          end if;
        end loop;
        select coalesce(jsonb_agg(item.id), '[]'::jsonb) into v_ids
        from jsonb_array_elements(v_part->'monthly') g,
             lateral jsonb_array_elements(g.value->'delete') item(id);
      else
        v_ids := v_part->'delete';
      end if;
      if jsonb_array_length(v_ids) = 0 then continue; end if;
      execute format(
        'delete from public.%I where id::text in (select jsonb_array_elements_text($1))',
        v_table
      ) using v_ids;
      get diagnostics v_changed = row_count;
      if v_changed <> jsonb_array_length(v_ids) then
        raise exception 'personal_date_cleanup_write_incomplete' using errcode = '42501';
      end if;
    end loop;
  end if;
  return jsonb_build_object(
    'token', v_token, 'reclaimed', v_reclaimed, 'monthly', v_monthly,
    'changed_modules', to_jsonb(v_changed_modules),
    'calendar_ids', case when p_confirmed_token is not null
      then coalesce(v_plan->'calendar_events'->'delete', '[]'::jsonb) else '[]'::jsonb end
  );
end;
$$;

create or replace function public.get_my_mutated_resource_usage(p_resource text)
returns bigint language plpgsql stable security definer set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;
  if p_resource is null or p_resource not in (
    'accounting_detail', 'point_record_detail', 'game_questions',
    'calendar_events', 'memory_trace'
  ) then
    raise exception 'invalid_usage_resource' using errcode = '22023';
  end if;
  return public.life_pilot_my_usage(p_resource);
end;
$$;

revoke all on function public.get_my_mutated_resource_usage(text) from public, anon;
grant execute on function public.get_my_mutated_resource_usage(text) to authenticated;
notify pgrst, 'reload schema';
commit;
