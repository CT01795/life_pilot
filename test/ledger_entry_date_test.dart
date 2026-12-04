import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/model_ledger_entry_date.dart';

void main() {
  test('only a successful creation resets the next entry date', () {
    var now = DateTime(2026, 12, 4, 12);
    final date = ModelLedgerEntryDate(now: () => now);
    expect(date.value, now);
    final backdated = DateTime(2026, 11, 20, 9);
    date.select(backdated);
    now = now.add(const Duration(minutes: 3));
    expect(date.value, backdated);
    date.didSave(created: false);
    expect(date.value, backdated);
    date.didSave(created: true);
    expect(date.value, now);
  });
}
