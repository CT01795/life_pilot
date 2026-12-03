import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_content_performance.dart';

ModelContentPerformance page(
  List<Map<String, dynamic>> rows, {
  String version = 'v1',
  Map<String, dynamic>? totals,
  int? nextOffset,
}) => ModelContentPerformance.fromPage({
  'items': rows,
  'snapshot_version': version,
  'next_offset': nextOffset,
  'totals': ?totals,
}, attractions: false);

void main() {
  test('appending reuses parsed rows and preserves full totals', () {
    final first = page(
      [
        {'id': 'first', 'page_views': 3},
      ],
      totals: {'page_views': 29},
      nextOffset: 1,
    );
    final second = page([
      {'id': 'first'},
      {'id': 'second', 'saves': 1},
    ]);
    final merged = first.appendPage(second);
    expect(merged.rows.map((row) => row['id']), ['first', 'second']);
    expect(merged.items.first, same(first.items.single));
    expect(merged.totalFor(ContentPerformanceMetric.pageViews), 29);
    expect(merged.hasMore, isFalse);
    expect(() => merged.rows.clear(), throwsUnsupportedError);
  });

  test('rejects appending a page from a different snapshot', () {
    expect(
      () => page([]).appendPage(page([], version: 'v2')),
      throwsStateError,
    );
  });
}
