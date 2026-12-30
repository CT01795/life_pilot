-- Read-only inventory. Run as an operator with access to the approval lists.
-- The acquisition approval is independent of each item's permission to publish.
begin read only;
set local statement_timeout = '15s';

with kinds(kind) as (values ('event'), ('place')),
published as (
  select 'event' as kind, to_jsonb(e) as item
  from public.recommended_events e where e.is_approved is true
  union all
  select 'place', to_jsonb(p)
  from public.recommended_attractions p where p.is_approved is true
),
classified as (
  select p.kind,
    case
      when s.endpoint is null then 'unmatched_import_endpoint'
      when not s.enabled then 'disabled'
      when s.expires_at <= now() then 'expired'
      else 'active'
    end as source_status
  from published p
  -- Match the recorded import endpoint, never a link supplied by a contributor.
  left join life_pilot_moderation.approved_import_sources s
    on s.endpoint = split_part(p.item->>'source', '?', 1)
    and p.item->>'source' !~ '[[:cntrl:]#\\]'
  where public.life_pilot_recommendation_provenance(p.item) is not null
    and life_pilot_moderation.has_current_reuse_approval(p.kind, p.item)
)
select k.kind,
  count(c.source_status) as public_with_reuse_approval,
  count(*) filter (where c.source_status = 'active') as active,
  count(*) filter (where c.source_status = 'disabled') as disabled,
  count(*) filter (where c.source_status = 'expired') as expired,
  count(*) filter (where c.source_status = 'unmatched_import_endpoint')
    as unmatched_import_endpoint
from kinds k left join classified c using (kind)
group by k.kind
order by k.kind;

rollback;
