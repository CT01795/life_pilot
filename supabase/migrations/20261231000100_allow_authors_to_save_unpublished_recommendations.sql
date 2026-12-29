begin;

-- PostgreSQL also checks SELECT visibility against the resulting row during
-- an UPDATE. Let the signed-in author see their own unpublished revision
-- after its fingerprint changes. Existing write policies and publication
-- triggers remain responsible for editing, suspension and review.
alter policy launch_recommendation_visibility on public.recommended_events
  using (
    (
      is_approved is not true
      and (select auth.uid()) is not null
      and lower(btrim(account)) =
          nullif(lower(btrim((select auth.jwt()) ->> 'email')), '')
    )
    or public.life_pilot_recommendation_visible(
      'event', id::text, account,
      public.life_pilot_recommendation_provenance(to_jsonb(recommended_events)),
      public.life_pilot_recommendation_fingerprint(to_jsonb(recommended_events))
    )
  );

alter policy launch_recommendation_visibility on public.recommended_attractions
  using (
    (
      is_approved is not true
      and (select auth.uid()) is not null
      and lower(btrim(account)) =
          nullif(lower(btrim((select auth.jwt()) ->> 'email')), '')
    )
    or public.life_pilot_recommendation_visible(
      'place', id::text, account,
      public.life_pilot_recommendation_provenance(to_jsonb(recommended_attractions)),
      public.life_pilot_recommendation_fingerprint(to_jsonb(recommended_attractions))
    )
  );

commit;
