import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('query reduction migration protects and combines all new reads', () {
    final sql = File(
      'supabase/migrations/20261118000400_query_reduction_followup.sql',
    ).readAsStringSync();

    expect(sql, contains('get_my_memory_window'));
    expect(
      sql,
      contains("'has_more', v_count > v_limit or v_next is not null"),
    );
    expect(sql, contains('get_admin_question_hint'));
    expect(
      sql,
      contains(
        "p_table_name not in ('game_grammar', 'game_sentence', 'game_translation')",
      ),
    );
    expect(sql, contains('get_missing_public_event_sources'));
    expect(sql, contains('unnest(coalesce(p_urls'));
    expect(sql, contains('dashboard_account_id_backfill_incomplete'));
    expect(
      sql,
      contains('drop function if exists public.get_my_memory_initial_window'),
    );
    expect(sql, contains("notify pgrst, 'reload schema'"));

    final paginationSql = File(
      'supabase/migrations/20261118000700_memory_window_pagination.sql',
    ).readAsStringSync();
    expect(paginationSql, contains('p_offset integer default 0'));
    expect(paginationSql, contains('offset v_offset'));
  });

  test('app uses combined reads and no name-only dashboard fallback', () {
    final game = File('lib/game/service_game.dart').readAsStringSync();
    final publicEvents = File(
      'lib/event/service_event_public.dart',
    ).readAsStringSync();
    final home = File(
      'lib/pages/home/widgets/dashboard/home_quick_record_navigation.dart',
    ).readAsStringSync();

    expect(game, contains("'get_admin_question_hint'"));
    expect(
      publicEvents,
      contains("'get_approved_missing_public_event_sources'"),
    );
    expect(publicEvents, isNot(contains("'get_missing_public_event_sources'")));
    expect(publicEvents, isNot(contains('checkIfUrlExists')));
    expect(home, isNot(contains('searchQuery: accountName')));
    expect(home, isNot(contains('service.fetchAccounts')));
  });
}
