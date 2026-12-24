import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_city_map.dart';
import 'package:life_pilot/memory_trace/widgets_memory_paging.dart';
import 'package:life_pilot/memory_trace/widgets_memory_results.dart';

void main() {
  testWidgets('memory map lists existing cities even with an empty timeline', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final selections = <String?>[];
    var clears = 0;
    Future<void> show(Map<String, int> counts) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WidgetsMemoryResults(
            counts: counts,
            total: 7,
            selectedCity: '台南',
            onSelectedCity: selections.add,
            scrollScope: 'unchanged search and dates',
            hasSnapshot: true,
            loading: false,
            failed: false,
            onRetry: () => fail('The map does not fetch more data'),
            empty: true,
            showMap: true,
            onClear: () => clears++,
            list: const Text('Memory timeline'),
          ),
        ),
      ),
    );
    for (final size in [const Size(900, 650), const Size(320, 680)]) {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await show(const {'台北': 5, 'Singapore': 2, '台南': 0});
      await tester.pumpAndSettle();
      expect(find.byType(WidgetsMemoryCityMap), findsOneWidget);
      final map = tester.widget<Image>(find.byType(Image));
      expect((map.image as AssetImage).assetName, 'assets/maps/taiwan.png');
      final taipei = find.widgetWithText(ListTile, '台北');
      final singapore = find.widgetWithText(ListTile, 'Singapore');
      expect(
        find.descendant(
          of: taipei,
          matching: find.text(loc.memoryCountForDay(5)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: singapore,
          matching: find.text(loc.memoryCountForDay(2)),
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(ListTile, '台南'), findsNothing);
      await tester.tap(find.byTooltip('台北 · ${loc.memoryCountForDay(5)}'));
      await tester.ensureVisible(singapore);
      await tester.tap(singapore);
      expect(tester.takeException(), isNull);
    }
    expect(selections, ['台北', 'Singapore', '台北', 'Singapore']);
    await show(const {});
    await tester.pumpAndSettle();
    expect(find.text(loc.memoryMapNoCities), findsOneWidget);
    await tester.ensureVisible(find.text(loc.clear));
    await tester.tap(find.text(loc.clear));
    expect(clears, 1);
  });

  testWidgets('empty results offer add or clear, not both', (tester) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var adds = 0;
    var clears = 0;
    for (final filtered in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WidgetsMemoryResults(
              counts: const {},
              total: 0,
              selectedCity: filtered ? 'Tainan' : null,
              onSelectedCity: (_) {},
              scrollScope: filtered,
              hasSnapshot: true,
              loading: false,
              failed: false,
              onRetry: () => fail('Empty results are not an error'),
              empty: true,
              showMap: false,
              onClear: filtered ? () => clears++ : null,
              onAdd: () => adds++,
              list: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(loc.memoryTraceZero),
        filtered ? findsNothing : findsOneWidget,
      );
      expect(
        find.text(loc.memoryNoFilterResults),
        filtered ? findsOneWidget : findsNothing,
      );
      expect(find.text(loc.eventAdd), filtered ? findsNothing : findsOneWidget);
      expect(find.text(loc.clear), filtered ? findsOneWidget : findsNothing);
      await tester.tap(find.text(filtered ? loc.clear : loc.eventAdd));
    }
    expect(adds, 1);
    expect(clears, 1);
  });

  testWidgets('next-page error retries only the footer action', (tester) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              const Text('Already-loaded memory'),
              WidgetsMemoryPaging(
                state: (
                  hasMore: true,
                  loading: false,
                  enabled: true,
                  failed: true,
                ),
                onLoadMore: () => retries++,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text(loc.memoryNextPageFailed), findsOneWidget);
    expect(find.text('Already-loaded memory'), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    expect(retries, 1);
    expect(find.text('Already-loaded memory'), findsOneWidget);
  });

  testWidgets('shared results keep city controls visible on first-page error', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var retries = 0;
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WidgetsMemoryResults(
            counts: const {'Taipei': 4, 'Tainan': 2},
            total: 6,
            selectedCity: 'Taipei',
            onSelectedCity: (city) => selected = city,
            scrollScope: ('account', 'Taipei'),
            hasSnapshot: false,
            loading: false,
            failed: true,
            onRetry: () => retries++,
            empty: true,
            showMap: false,
            list: const Text('Result rows'),
          ),
        ),
      ),
    );
    expect(find.text('Taipei (4)'), findsOneWidget);
    expect(find.text(loc.dashboardLoadFailed), findsOneWidget);
    expect(find.text(loc.memoryTraceZero), findsNothing);
    await tester.tap(find.text('Tainan (2)'));
    await tester.tap(find.byTooltip(loc.retry));
    expect(selected, 'Tainan');
    expect(retries, 1);
  });

  testWidgets(
    'refresh keeps offset; changing filters or returning to an old city resets it',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      Future<void> show(
        String city, {
        bool showMap = false,
        bool failed = false,
        int revision = 0,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WidgetsMemoryResults(
                counts: const {'Taipei': 4, 'Tainan': 2},
                total: 6,
                selectedCity: city,
                onSelectedCity: (_) {},
                scrollScope: city,
                hasSnapshot: true,
                loading: false,
                failed: failed,
                onRetry: () {},
                empty: false,
                showMap: showMap,
                list: ListView.builder(
                  key: const PageStorageKey('timeline'),
                  controller: scroll,
                  itemExtent: 60,
                  itemCount: 100,
                  itemBuilder: (_, index) => Text('$revision: $index'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show('Taipei');
      scroll.jumpTo(720);
      await tester.pump();
      await show('Taipei', revision: 1);
      expect(scroll.offset, 720);
      await show('Taipei', revision: 1, failed: true);
      expect(scroll.offset, 720);
      expect(find.text('Taipei (4)'), findsOneWidget);
      expect(find.text('1: 13'), findsOneWidget);
      await show('Taipei', showMap: true);
      await show('Taipei', revision: 2);
      expect(scroll.offset, 720);
      await show('Tainan');
      expect(scroll.offset, 0);
      scroll.jumpTo(360);
      await tester.pump();
      await show('Taipei');
      expect(scroll.offset, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
