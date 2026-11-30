import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vendor catalog is constructed only after the revision changes', () {
    final sql = File(
      'supabase/migrations/20261130000300_vendor_catalog_revision_before_payload.sql',
    ).readAsStringSync();
    expect(sql, contains('p_day_start, p_force_refresh, false'));
    expect(sql, contains('stable security definer'));
    expect(sql, contains('after insert or update or delete'));
    expect(sql, contains('after truncate'));
    expect(sql, contains('old.billing_cycle'));
    expect(sql, contains('new.analytics_days'));
    expect(sql, isNot(contains('old.was_used')));
    expect(
      sql,
      contains(
        "if v_version is distinct from p_known_version then\n    v_plans := coalesce(public.get_pricing_catalog(true)",
      ),
    );
    expect(sql, isNot(contains('drop function')));
  });

  test('matching vendor catalog version omits only plans', () {
    final sql = File(
      'supabase/migrations/20261127000300_vendor_dashboard_catalog_revision.sql',
    ).readAsStringSync();
    expect(sql, contains('p_day_start, p_force_refresh, p_include_plans'));
    expect(sql, contains('v_version = p_known_plans_version'));
    expect(sql, contains("jsonb_set(v_dashboard, '{plans}', 'null'::jsonb)"));
    expect(sql, contains('from public, anon'));
    expect(sql, isNot(contains('drop function')));
  });
  test('vendor dashboard bootstrap combines the three dashboard reads', () {
    final sql = File(
      'supabase/migrations/20261119000300_vendor_dashboard_bootstrap.sql',
    ).readAsStringSync();

    expect(sql, contains('get_my_vendor_subscription_status()'));
    expect(sql, contains('get_my_vendor_dashboard_metrics(p_day_start)'));
    expect(sql, contains("get_pricing_catalog(true) -> 'versions'"));
    expect(sql, contains('perform public.ensure_my_vendor_account()'));
    expect(sql, contains('recommended_events_vendor_active_idx'));
    expect(sql, contains('recommended_attractions_vendor_active_idx'));
    expect(
      sql,
      contains(
        'grant execute on function public.get_my_vendor_dashboard_bootstrap',
      ),
    );
    expect(sql, contains('to authenticated, service_role'));
    expect(sql, contains('from public, anon'));
  });

  test('vendor dashboard follow-up caches metrics and refreshes five cards', () {
    final sql = File(
      'supabase/migrations/20261120000100_vendor_dashboard_metrics_cache.sql',
    ).readAsStringSync();

    expect(sql, contains('life_pilot_cached_vendor_dashboard_metrics'));
    expect(sql, contains('get_my_vendor_dashboard_metrics(p_day_start)'));
    expect(sql, contains('vendor_dashboard_metrics_cache'));
    expect(sql, contains("interval '5 minutes'"));
    expect(sql, contains('p_force_refresh boolean default false'));
    expect(sql, contains('life_pilot_invalidate_vendor_metrics_cache'));
    expect(sql, contains('get_my_vendor_recent_submissions'));
    expect(
      sql,
      contains("jsonb_agg(to_jsonb(ranked) - 'ordinal' order by ordinal)"),
    );
    expect(
      sql,
      contains(
        'revoke all on table public.vendor_dashboard_metrics_cache\n  from public, anon, authenticated',
      ),
    );
  });

  test('vendor totals are incremental and plans can be omitted', () {
    final sql = File(
      'supabase/migrations/20261120000200_vendor_dashboard_incremental_totals.sql',
    ).readAsStringSync();

    expect(sql, contains('vendor_dashboard_aggregates'));
    expect(sql, contains('life_pilot_update_vendor_aggregate'));
    expect(sql, contains('after insert or delete or update of account'));
    expect(sql, contains('get_my_vendor_recent_submissions(p_day_start)'));
    expect(sql, contains('p_include_plans boolean default true'));
    expect(sql, contains('case when coalesce(p_include_plans, true)'));
    expect(
      sql,
      contains(
        'revoke all on table public.vendor_dashboard_aggregates\n  from public, anon, authenticated',
      ),
    );
  });

  test('forced vendor refresh reconciles source rows before reading totals', () {
    final sql = File(
      'supabase/migrations/'
      '20261123000100_vendor_dashboard_force_reconcile.sql',
    ).readAsStringSync();

    expect(sql, contains('life_pilot_rebuild_vendor_dashboard_aggregate'));
    expect(sql, contains('from public.recommended_events event'));
    expect(sql, contains('from public.recommended_attractions attraction'));
    expect(
      sql,
      contains(
        'perform public.life_pilot_rebuild_vendor_dashboard_aggregate(v_email)',
      ),
    );
    expect(
      sql,
      contains(
        'revoke all on function '
        'public.life_pilot_rebuild_vendor_dashboard_aggregate(text)',
      ),
    );
  });
}
