import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SQL removes only the local zero-price restriction', () {
    final sql = File(
      'supabase/migrations/20261127000500_allow_free_local_pricing_save.sql',
    ).readAsStringSync();
    String clause(String name) => RegExp(
      '$name constant text := '
      r'\$clause\$(.*?)\$clause\$',
    ).firstMatch(sql)!.group(1)!;
    final before = clause('v_before');
    final after = clause('v_after');
    expect(before, contains("or (v_storage='local' and v_price=0)"));
    expect(
      after,
      before.replaceFirst(" or (v_storage='local' and v_price=0)", ''),
    );
    expect(sql, contains('pg_get_functiondef(v_rpc)'));
    expect(sql, contains('execute replace(v_definition, v_before, v_after)'));
    expect(sql, contains('admin_save_pricing_version_definition_changed'));
  });
}
