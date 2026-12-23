import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/l10n/app_localizations_en.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/model_event_weather.dart';

class _Controller extends ChangeNotifier implements ControllerEvent {
  @override
  List<EventWeather>? getForecast({required String locationDisplay}) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingLocale extends AppLocalizationsEn {
  int reads = 0;
  @override
  String get free {
    reads++;
    return super.free;
  }
}

EventItem _memory(int count, {bool withLinks = false}) => EventItem(
  id: 'parent',
  name: 'Parent',
  startDate: DateTime(2026, 10, 1),
  subEvents: List.generate(
    count,
    (i) => EventItem(
      id: 'child-$i',
      name: 'Child $i',
      isFree: true,
      startDate: DateTime(2026, 10, 1),
      masterUrl: withLinks ? 'https://example.test/child/$i' : null,
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('compact notebook separates actions and offline photo states', (
    tester,
  ) async {
    final loc = AppLocalizationsEn();
    var detailOpens = 0;
    var copies = 0;
    var current = true;
    Future<void> mount({required bool hasPhoto}) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Center(
              child: SizedBox(
                width: 270,
                child: SingleChildScrollView(
                  child: WidgetsMemoryCard.summary(
                    eventViewModel: EventViewModel.buildEventViewModel(
                      event: EventItem(
                        id: 'notebook-entry',
                        name: 'An afternoon to remember',
                        description: 'We found a quiet spot to sit.',
                        hasUnprojectedImage: hasPhoto,
                      ),
                      parentLocation: '',
                      canDelete: false,
                      loc: loc,
                      tableName: TableNames.memoryTrace,
                    ),
                    offline: true,
                    isCurrent: () => current,
                    onTap: () => detailOpens++,
                    onCopy: () => copies++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await mount(hasPhoto: false);
    expect(find.byIcon(Icons.notes_rounded), findsOneWidget);
    expect(find.text(loc.offlineImageUnavailable), findsNothing);
    expect(find.byTooltip(loc.copyContent), findsNothing);
    await tester.ensureVisible(find.byTooltip(loc.moreActions));
    await tester.tap(find.byTooltip(loc.moreActions));
    await tester.pump();
    expect(detailOpens, 0);
    await tester.ensureVisible(find.byTooltip(loc.copyContent));
    await tester.tap(find.byTooltip(loc.copyContent));
    expect(copies, 1);
    current = false;
    await tester.tap(find.byTooltip(loc.copyContent));
    expect(copies, 1);
    expect(detailOpens, 0);

    await mount(hasPhoto: true);
    expect(find.byIcon(Icons.notes_rounded), findsNothing);
    expect(find.text(loc.offlineImageUnavailable), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final offline in [false, true]) {
    testWidgets(
      'summary uses its ID and ignores stale taps (offline=$offline)',
      (tester) async {
        var current = true;
        var taps = 0;
        final model = EventViewModel.buildEventViewModel(
          event: _memory(1),
          parentLocation: '',
          canDelete: false,
          loc: AppLocalizationsEn(),
          tableName: TableNames.memoryTrace,
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WidgetsMemoryCard.summary(
                eventViewModel: model,
                offline: offline,
                isCurrent: () => current,
                onTap: () => taps++,
              ),
            ),
          ),
        );
        expect(find.byKey(const ValueKey('parent')), findsOneWidget);
        expect(find.text('Child 0'), findsNothing);
        await tester.tap(find.text('Parent'));
        expect(taps, 1);
        current = false;
        await tester.tap(find.text('Parent'));
        expect(taps, 1);
      },
    );
  }

  test('view model only formats child records when accessed', () {
    final loc = _CountingLocale();
    final model = EventViewModel.buildEventViewModel(
      event: _memory(1000),
      parentLocation: '',
      canDelete: false,
      loc: loc,
      tableName: TableNames.memoryTrace,
    );
    expect(loc.reads, 0);
    expect(model.subEvents.length, 1000);
    expect(model.subEvents.isNotEmpty, true);
    expect(loc.reads, 0);
    expect(model.subEvents.take(3).map((item) => item.name), [
      'Child 0',
      'Child 1',
      'Child 2',
    ]);
    expect(loc.reads, 3);
    expect(identical(model.subEvents[0], model.subEvents[0]), true);
    expect(loc.reads, 3);
  });

  testWidgets('list skips child widgets; full preview retains all', (
    tester,
  ) async {
    final controller = _Controller();
    addTearDown(controller.dispose);
    final model = EventViewModel.buildEventViewModel(
      event: _memory(8),
      parentLocation: '',
      canDelete: false,
      loc: AppLocalizationsEn(),
      tableName: TableNames.memoryTrace,
    );
    var taps = 0;
    Widget screen({required bool showSubEvents}) => MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: WidgetsMemoryCard(
            weather: (changes: controller, read: controller.getForecast),
            eventViewModel: model,
            showSubEvents: showSubEvents,
            onOpenMap: () {},
            onOpenLink: () {},
            onTap: () => taps++,
          ),
        ),
      ),
    );
    await tester.pumpWidget(screen(showSubEvents: false));
    await tester.pumpAndSettle();
    expect(find.textContaining('Child '), findsNothing);
    await tester.tap(find.text('Parent'));
    expect(taps, 1);
    await tester.pumpWidget(screen(showSubEvents: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('Child '), findsNWidgets(8));
    expect(find.byType(TextButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('child links in a memory do not open the parent link', (
    tester,
  ) async {
    final opened = <String?>[];
    final model = EventViewModel.buildEventViewModel(
      event: _memory(1, withLinks: true),
      parentLocation: '',
      canDelete: false,
      loc: AppLocalizationsEn(),
      tableName: TableNames.memoryTrace,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WidgetsMemoryCard(
            eventViewModel: model,
            onOpenMap: null,
            onOpenLink: () => fail('The parent link must not open'),
            onOpenSubLink: (sub) => opened.add(sub.masterUrl),
          ),
        ),
      ),
    );
    await tester.tap(find.text(AppLocalizationsEn().openEventLink));
    expect(opened, ['https://example.test/child/0']);
  });
}
