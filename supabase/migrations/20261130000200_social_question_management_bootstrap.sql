begin;

create or replace function public.get_my_social_question_management_page(
  p_keyword text, p_category text, p_status text, p_limit integer
)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $function$
declare
  v_rows jsonb;
  v_categories jsonb;
  v_has_more boolean;
begin
  if auth.uid() is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if p_limit is null or p_limit not between 1 and 50 then
    raise exception 'Invalid social question page limit' using errcode = '22023';
  end if;

  select coalesce(jsonb_agg(to_jsonb(q) - 'ordinality' order by q.ordinality), '[]'::jsonb)
  into v_rows
  from public.get_my_social_questions_page(
    p_keyword => p_keyword, p_category => p_category, p_status => p_status,
    p_offset => 0, p_limit => p_limit
  ) with ordinality as q;

  v_has_more := coalesce((v_rows -> 0 ->> 'total_count')::bigint > p_limit, false);

  select coalesce(jsonb_agg(c.category order by c.category), '[]'::jsonb)
  into v_categories from public.get_my_social_question_categories() as c(category);

  return jsonb_build_object('rows', v_rows, 'categories', v_categories, 'has_more', v_has_more);
end;
$function$;

revoke all on function public.get_my_social_question_management_page(text, text, text, integer)
  from public, anon;
grant execute on function public.get_my_social_question_management_page(text, text, text, integer)
  to authenticated, service_role;

notify pgrst, 'reload schema';
commit;
