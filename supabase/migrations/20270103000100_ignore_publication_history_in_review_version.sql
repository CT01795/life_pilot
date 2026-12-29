begin;

-- The publication-history trigger updates was_approved before the materials
-- gate runs. The flag is not content and must not invalidate the review that
-- authorizes that same publication. Keep the history trigger and gates intact.
create or replace function life_pilot_moderation.report_review_version(p_submission jsonb)
returns text language sql immutable set search_path = ''
as $$
  select encode(sha256(convert_to((p_submission - array[
    'is_approved','was_approved','launch_reuse_credit','launch_reviewed_cover',
    'like_counts','dislike_counts','page_views','card_clicks','saves','registration_clicks'
  ])::text, 'UTF8')), 'hex');
$$;

commit;
