import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_results.dart';

void main() {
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
                failed: false,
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
