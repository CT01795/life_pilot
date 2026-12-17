import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ledger event lookup is bounded and authenticated', () {
    final sql = File(
      'supabase/migrations/20261217000100_rank_eligible_event_ledger_accounts.sql',
    ).readAsStringSync();

    expect(sql, contains('get_my_ledger_account_by_event'));
    expect(sql, contains("p_kind not in ('accounting', 'points')"));
    expect(sql, contains('account_row.id::text = p_event_id'));
    expect(sql, contains('detail.event_id::text = p_event_id'));
    expect(sql, contains('join public.accounting_account linked_account'));
    expect(sql, contains('join public.point_record_account linked_account'));
    expect(
      RegExp(
        r'linked_account.is_valid is true\s+order by detail.date desc nulls last, detail.id::text',
      ).allMatches(sql),
      hasLength(2),
    );
    expect(sql, contains('limit 1'));
    expect(sql, contains('to authenticated, service_role'));
    expect(sql, contains('from public, anon'));
  });
}
