import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_collapsible_search_panel.dart';

void main() {
  testWidgets('compact search gives results room and clear remains available', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const title = '搜尋與篩選';
    const keyword = '親子展覽';
    const city = '台北';
    const clearLabel = '清除全部';
    const collapseLabel = '查看結果';
    const collapseHeaderLabel = '收起篩選';
    const results = ValueKey('results');
    final text = TextEditingController(text: '親子展覽');
    addTearDown(text.dispose);
    var expanded = false;
    var filtered = true;
    var citySelected = true;
    var clears = 0;
    var maxFilterHeight = 200.0;
    late StateSetter update;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              update = setState;
              return Column(
                children: [
                  WidgetsCollapsibleSearchPanel(
                    title: title,
                    activeFilters: [
                      if (citySelected)
                        (
                          label: city,
                          remove: () => setState(() => citySelected = false),
                        ),
                      if (filtered)
                        (
                          label: keyword,
                          remove: () => setState(() => filtered = false),
                        ),
                    ],
                    expanded: expanded,
                    onToggle: () => setState(() => expanded = !expanded),
                    buildFilters: (_) => Column(
                      children: [
                        TextField(controller: text),
                        for (var i = 0; i < 10; i++)
                          ListTile(title: Text('Filter $i')),
                      ],
                    ),
                    maxFilterHeight: maxFilterHeight,
                    clearLabel: clearLabel,
                    collapseHeaderLabel: collapseHeaderLabel,
                    collapseLabel: collapseLabel,
                    onClear: filtered
                        ? () => setState(() {
                            filtered = false;
                            citySelected = false;
                            text.clear();
                            clears++;
                          })
                        : null,
                  ),
                  const Expanded(child: SizedBox.expand(key: results)),
                ],
              );
            },
          ),
        ),
      ),
    );
    expect(find.text(keyword), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(collapseLabel), findsNothing);
    final compactHeight = tester.getSize(find.byKey(results)).height;

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    final scrollbar = tester.widget<Scrollbar>(find.byType(Scrollbar).last);
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.interactive, isTrue);
    final expandedHeight = tester.getSize(find.byKey(results)).height;
    expect(expandedHeight, greaterThan(100));
    expect(expandedHeight, lessThan(compactHeight));
    expect(clears, 0);

    expect(find.text(collapseLabel).hitTestable(), findsOneWidget);
    await tester.tap(find.text(collapseLabel));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(text.text, '親子展覽');
    expect(find.text(keyword), findsOneWidget);
    expect(tester.getSize(find.byKey(results)).height, compactHeight);

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    update(() => maxFilterHeight = 90);
    await tester.pumpAndSettle();
    expect(find.text(collapseLabel), findsNothing);
    expect(find.text(collapseHeaderLabel).hitTestable(), findsOneWidget);
    await tester.tap(find.text(collapseHeaderLabel));
    await tester.pumpAndSettle();
    expect(find.text(keyword), findsOneWidget);
    expect(text.text, '親子展覽');
    expect(clears, 0);

    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.byTooltip('${loc.clear}: $city'));
    await tester.pumpAndSettle();
    expect(find.text(city), findsNothing);
    expect(find.text(keyword), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(clears, 0);
    await tester.tap(find.text(clearLabel));
    await tester.pumpAndSettle();
    expect(clears, 1);
    expect(find.text(keyword), findsNothing);
    expect(find.text(clearLabel), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
