import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';

void main() {
  testWidgets('home overview fits a narrow phone with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(240, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: TodayLifeOverviewCard(
                overview: (
                  events: [],
                  scheduleReady: false,
                  scheduleLoading: true,
                  accounting: (
                    hasAccount: false,
                    ready: false,
                    loading: true,
                    total: null,
                  ),
                  points: (
                    hasAccount: false,
                    ready: false,
                    loading: true,
                    total: null,
                  ),
                  currency: '',
                ),
                showPoints: true,
                onSchedulePressed: _noop,
                onAccountingPressed: _noop,
                onPointsPressed: _noop,
                onAccountingQuickAdd: _noop,
                onPointsQuickAdd: _noop,
                onDiscoverEvents: _noop,
                onDiscoverPlaces: _noop,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(3));
    expect(find.text('0'), findsNothing);
  });

  testWidgets('home notebook distinguishes upcoming, empty and failed reads', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 9);
    final event = CalendarEvent(
      id: 'event',
      name: 'A walk in the park',
      startDate: tomorrow,
    );
    var adds = 0, retries = 0, opens = 0;
    Future<void> show(
      List<CalendarEvent> events, {
      bool ready = true,
      bool failed = false,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: TodayLifeOverviewCard(
              overview: (
                events: events,
                scheduleReady: ready,
                scheduleLoading: false,
                accounting: (
                  hasAccount: true,
                  ready: true,
                  loading: false,
                  total: 125,
                ),
                points: (
                  hasAccount: false,
                  ready: true,
                  loading: false,
                  total: null,
                ),
                currency: 'TWD',
              ),
              showPoints: false,
              scheduleFailed: failed,
              onSchedulePressed: () => opens++,
              onAccountingPressed: _noop,
              onPointsPressed: _noop,
              onAccountingQuickAdd: null,
              onPointsQuickAdd: null,
              onAddSchedule: () => adds++,
              onRetrySchedule: () async {
                retries++;
              },
            ),
          ),
        ),
      ),
    );

    await show([event]);
    expect(find.text(event.name), findsOneWidget);
    expect(find.text(loc.calendarDayEmpty), findsNothing);
    expect(find.text(loc.todayPoints), findsNothing);
    await tester.tap(find.text(event.name));
    expect(opens, 1);

    await show([]);
    expect(find.text(loc.calendarDayEmpty), findsOneWidget);
    await tester.tap(find.text(loc.addSchedule));
    expect(adds, 1);

    await show([], ready: false, failed: true);
    expect(find.text(loc.calendarDayEmpty), findsNothing);
    expect(find.text(loc.addSchedule), findsNothing);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(retries, 1);
    expect(find.text('125 TWD'), findsOneWidget);

    await show([event], failed: true);
    expect(find.text(event.name), findsOneWidget);
    expect(find.text(loc.retry), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
