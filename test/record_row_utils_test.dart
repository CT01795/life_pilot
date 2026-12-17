import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/record_row_utils.dart';

void main() {
  test('linked account ranking orders dates and IDs, without duplicates', () {
    expect(
      rankLinkedLedgerAccountIds([
        {'id': 'older', 'account_id': 'old', 'date': '2026-09-01'},
        {'id': 'a', 'account_id': 'first-tie', 'date': '2026-10-01'},
        {'id': 'b', 'account_id': 'second-tie', 'date': '2026-10-01'},
        {'id': 'older-copy', 'account_id': 'second-tie', 'date': '2026-09-20'},
        {'id': 'no-date', 'account_id': 'undated'},
      ]),
      ['second-tie', 'first-tie', 'old', 'undated'],
    );
  });
}
