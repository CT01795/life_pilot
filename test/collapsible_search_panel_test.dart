import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/widgets/widgets_collapsible_search_panel.dart';

void main() {
  testWidgets('compact search gives results room and clear remains available', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const title = '搜尋與篩選';
    const summary = '親子展覽 · 台北 · 免費';
    const clearLabel = '清除全部';
    const collapseLabel = '查看結果';
    const results = ValueKey('results');
    final text = TextEditingController(text: '親子展覽');
    addTearDown(text.dispose);
    var expanded = false;
    var filtered = true;
    var clears = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) => Column(
              children: [
                WidgetsCollapsibleSearchPanel(
                  title: title,
                  summary: filtered ? summary : '',
                  expanded: expanded,
                  onToggle: () => setState(() => expanded = !expanded),
                  buildFilters: (_) => Column(
                    children: [
                      TextField(controller: text),
                      for (var i = 0; i < 10; i++)
                        ListTile(title: Text('Filter $i')),
                    ],
                  ),
                  maxFilterHeight: 200,
                  clearLabel: clearLabel,
                  collapseLabel: collapseLabel,
                  onClear: filtered
                      ? () => setState(() {
                          filtered = false;
                          text.clear();
                          clears++;
                        })
                      : null,
                ),
                const Expanded(child: SizedBox.expand(key: results)),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text(summary), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(collapseLabel), findsNothing);
    final compactHeight = tester.getSize(find.byKey(results)).height;

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    final expandedHeight = tester.getSize(find.byKey(results)).height;
    expect(expandedHeight, greaterThan(100));
    expect(expandedHeight, lessThan(compactHeight));
    expect(clears, 0);

    expect(find.text(collapseLabel).hitTestable(), findsOneWidget);
    await tester.tap(find.text(collapseLabel));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(text.text, '親子展覽');
    expect(find.text(summary), findsOneWidget);
    expect(tester.getSize(find.byKey(results)).height, compactHeight);

    await tester.tap(find.text(clearLabel));
    await tester.pumpAndSettle();
    expect(clears, 1);
    expect(find.text(summary), findsNothing);
    expect(find.text(clearLabel), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
