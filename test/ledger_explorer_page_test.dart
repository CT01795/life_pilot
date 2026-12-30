import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/repository_ledger_explorer.dart';

void main() {
  test(
    'selected local dates filter all matching rows and totals before paging',
    () {
      final start = DateTime(2026, 12, 3);
      final end = DateTime(2026, 12, 4);
      final filter = LedgerExplorerFilter(fromDay: start, throughDay: start);
      final page = RepositoryLedgerExplorer.localPage(
        [
          for (var i = 0; i < 41; i++)
            {'id': '$i', 'date': start.toUtc().toIso8601String(), 'value': 2},
          {
            'id': 'before',
            'date': start
                .subtract(const Duration(seconds: 1))
                .toUtc()
                .toIso8601String(),
            'value': 100,
          },
          {'id': 'after', 'date': end.toUtc().toIso8601String(), 'value': 100},
          {'id': 'undated', 'value': 100},
        ],
        filter: filter,
        offset: 0,
      );
      expect(page.rows, hasLength(40));
      expect(page.nextOffset, 40);
      expect(page.totals, (positive: 82, negative: 0));
      expect(page.accountTotal, 382);
    },
  );
  test('local ordering compares date offsets as instants', () {
    final result = RepositoryLedgerExplorer.localPage(
      [
        {'id': 'older', 'date': '2026-12-03T10:00:00+08:00'},
        {'id': 'newer', 'date': '2026-12-03T03:00:00Z'},
        {'id': 'unknown', 'date': 'invalid'},
      ],
      filter: const LedgerExplorerFilter(),
      offset: 0,
    );
    expect(result.rows.map((row) => row['id']), ['newer', 'older', 'unknown']);
    expect(result.latest?['id'], 'newer');
  });
  test('first page totals cover all matches, not only visible rows', () {
    final rows = [
      for (var i = 0; i < 41; i++)
        {
          'id': 'food-$i',
          'date': '2026-12-03',
          'description': 'Tea %_',
          'primary_category': 'food',
          'currency': 'TWD',
          'value': i == 0 ? 12 : -2,
        },
      {
        'id': 'other-currency',
        'description': 'Tea %_',
        'primary_category': 'food',
        'currency': 'USD',
        'value': -3,
      },
      {
        'id': 'nonmatch',
        'description': 'Tea xy',
        'primary_category': 'food',
        'currency': 'TWD',
        'value': -1,
      },
    ];
    const filter = LedgerExplorerFilter(
      keyword: ' %_ ',
      category: 'food',
      currency: 'TWD',
    );
    final first = RepositoryLedgerExplorer.localPage(
      rows,
      filter: filter,
      offset: 0,
    );
    expect(first.totals, (positive: 12, negative: -80));
    expect(first.rows, hasLength(40));
    final second = RepositoryLedgerExplorer.localPage(
      rows,
      filter: filter,
      offset: first.nextOffset!,
    );
    expect(second.rows, hasLength(2));
    expect(second.nextOffset, isNull);
    expect(second.totals, isNull);
    expect(
      [...first.rows, ...second.rows].map((row) => row['id']).toSet(),
      hasLength(42),
    );
  });

  test('category search works without matching the raw category text', () {
    const filter = LedgerExplorerFilter(keyword: '餐飲', categoryKeys: {'food'});
    final matches = filter.prepareMatcher();
    expect(matches({'description': 'Tea', 'primary_category': 'food'}), isTrue);
    expect(
      matches({'description': 'Tea', 'primary_category': 'other'}),
      isFalse,
    );
  });
}
