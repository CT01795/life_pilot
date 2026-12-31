import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event_regions.dart';
import 'package:life_pilot/event/widgets_recommendation_city_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  test('city search preserves keys and accepts common name variants', () {
    const cities = ['台北', '台中', '宜蘭', 'Singapore'];
    expect(matchingEventRegions(cities, ' 臺北市 '), ['台北']);
    expect(matchingEventRegions(cities, '臺'), ['台北', '台中']);
    expect(matchingEventRegions(cities, '宜蘭縣'), ['宜蘭']);
    expect(matchingEventRegions(cities, 'SING'), ['Singapore']);
    expect(matchingEventRegions(cities, '市'), isEmpty);
    expect(matchingEventRegions(cities, ''), cities);
  });

  testWidgets(
    'selects a city, clears just the city, and discards stale choices',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final current = ValueNotifier(true);
      addTearDown(current.dispose);
      String? selected = '台中';
      final changes = <String?>[];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => pickRecommendationCity(
                  context: context,
                  sourceScope: (
                    changes: current,
                    isCurrent: () => current.value,
                  ),
                  selectedCity: selected,
                  cities: const ['台中', '台北', '宜蘭'],
                  onChanged: (city) {
                    selected = city;
                    changes.add(city);
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      Future<void> open() async {
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
      }

      await open();
      expect(
        tester.widget<ListTile>(find.widgetWithText(ListTile, '台中')).selected,
        isTrue,
      );
      await tester.enterText(find.byType(TextField), '臺北市');
      await tester.pumpAndSettle();
      expect(find.text('宜蘭'), findsNothing);
      await tester.tap(find.text('台北'));
      await tester.pumpAndSettle();
      expect(changes, ['台北']);

      await open();
      await tester.enterText(find.byType(TextField), '無相符');
      await tester.pumpAndSettle();
      expect(find.text('目前載入的城市沒有符合項目。'), findsOneWidget);
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      expect(changes, ['台北', null]);

      await open();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(changes, ['台北', null]);

      await open();
      current.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(changes, ['台北', null]);
    },
  );
}
