begin;

-- Read-only presentation metadata for existing admin detail routes.
-- Use the existing source decision; do not change it or expose private evidence.
create or replace function life_pilot_moderation.recommendation_source_review_payload(p_submission jsonb)
returns jsonb language sql stable set search_path = ''
as $$
  with provenance as (
    select public.life_pilot_recommendation_provenance(p_submission) as source
  )
  select jsonb_build_object(
    'import_source', p.source,
    'reuse_credit', nullif(btrim(p_submission->>'launch_reuse_credit'), ''),
    'acquisition_status', case
      when p.source is null then null
      when not life_pilot_moderation.import_source_allowed(p.source) then 'not_allowed'
      when exists (
        select from life_pilot_moderation.approved_import_sources s
        where s.endpoint = split_part(p.source, '?', 1)
      ) then 'verified'
      else 'provisional_unverified'
    end
  )
  from provenance p;
$$;

notify pgrst, 'reload schema';
commit;
