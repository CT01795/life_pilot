import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_search_filter.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_collapsible_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';

void main() {
  testWidgets('keywords wrap to a new row in collapsed and expanded search', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(260, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final text = TextEditingController();
    final scope = ValueNotifier(true);
    addTearDown(text.dispose);
    addTearDown(scope.dispose);
    const first = 'Children’s activity workshop';
    const second = 'Weekend museum exhibition';
    const longKeyword =
        'A very long family activity keyword with a phrase that must wrap';
    final filter = SearchFilter()..tags = [first, second, longKeyword];
    var expanded = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              final loc = AppLocalizations.of(context)!;
              return WidgetsCollapsibleSearchPanel(
                title: 'Filters',
                activeFilters: [
                  for (final keyword in filter.tags)
                    SearchFilterChip(label: keyword, remove: () {}),
                ],
                expanded: expanded,
                onToggle: () => setState(() => expanded = !expanded),
                maxFilterHeight: 440,
                clearLabel: loc.clear,
                buildFilters: (_) => buildEventSearchPanel(
                  loc: loc,
                  captureDateScope: () =>
                      (changes: scope, isCurrent: () => true),
                  filter: filter,
                  textController: text,
                  showDate: false,
                  onChanged: (_) {},
                  onSubmitted: (_) {},
                  onRemoveTag: (_) {},
                  onStart: (_) {},
                  onEnd: (_) {},
                ),
              );
            },
          ),
        ),
      ),
    );

    void expectWrap() {
      expect(
        tester.getTopLeft(find.text(second)).dy,
        greaterThan(tester.getTopLeft(find.text(first)).dy),
      );
      expect(
        tester.getSize(find.text(longKeyword)).height,
        greaterThan(tester.getSize(find.text(first)).height),
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    }

    expectWrap();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expectWrap();
  });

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
                        SearchFilterChip(
                          label: city,
                          remove: () => setState(() => citySelected = false),
                        ),
                      if (filtered)
                        SearchFilterChip(
                          label: keyword,
                          remove: () => setState(() => filtered = false),
                        ),
                    ],
                    expanded: expanded,
                    onKeywordSearch: !filtered
                        ? () => setState(() => expanded = true)
                        : null,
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
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('2')),
      findsOneWidget,
    );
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

    expect(find.text(city), findsOneWidget);
    await tester.tap(find.text(city));
    await tester.pumpAndSettle();
    update(() => maxFilterHeight = 90);
    await tester.pumpAndSettle();
    expect(find.text(collapseLabel), findsNothing);
    expect(find.text(collapseHeaderLabel).hitTestable(), findsOneWidget);
    await tester.tap(find.text(collapseHeaderLabel));
    await tester.pumpAndSettle();
    expect(find.text(keyword), findsOneWidget);
    expect(find.text(city), findsOneWidget);
    expect(text.text, '親子展覽');
    expect(clears, 0);

    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.byTooltip('${loc.clear}: $city'));
    await tester.pumpAndSettle();
    expect(find.text(city), findsNothing);
    expect(find.text(keyword), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(clears, 0);
    await tester.tap(find.text(clearLabel));
    await tester.pumpAndSettle();
    expect(clears, 1);
    expect(find.text(keyword), findsNothing);
    expect(find.byType(Badge), findsNothing);
    expect(find.text(clearLabel), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip(loc.searchKeywords));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip(loc.searchKeywords), findsNothing);
    expect(clears, 1);
  });
}
