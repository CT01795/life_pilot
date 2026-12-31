import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/page_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  @override
  String? get currentAccount => 'test@example.com';
  @override
  DataStorageLocation get preferredStorage => DataStorageLocation.cloud;
}

class _Notifications implements ControllerNotification {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Calendar extends ControllerCalendar {
  _Calendar(this.model, ControllerAuth auth, ProviderLocale locale)
    : super(
        modelCalendar: model,
        serviceEvent: ServiceEvent(),
        auth: auth,
        controllerNotification: _Notifications(),
        serviceWeather: ServiceWeather(),
        localeProvider: locale,
        tableName: TableNames.calendarEvents,
        toTableName: TableNames.memoryTrace,
        closeText: 'Close',
      );
  final ModelCalendar model;
  var status = (loading: false, failed: false);
  int retries = 0;
  @override
  ({bool loading, bool failed}) get visibleMonthLoad => status;
  @override
  Future<void> Function()? get visibleMonthRetry => status.failed
      ? () async {
          retries++;
        }
      : null;
  @override
  Future<void> init({bool Function()? isViewCurrent}) async {}
  @override
  Future<void> goToMonth({required DateTime month}) async {
    model.currentMonth = month;
  }

  void signal() => notifyListeners();
}

void main() {
  testWidgets('month feedback keeps the events retry in place', (tester) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var requests = 0;
    Future<void> show({
      bool loading = false,
      bool failed = false,
      bool retrying = false,
      bool hasSnapshot = false,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CalendarViewport(
            weekdayHeader: const Text('Weekdays'),
            monthView: Text(hasSnapshot ? 'Cached event' : 'Month grid'),
            loading: loading,
            hasSnapshot: hasSnapshot,
            eventsFailed: failed,
            retryingEvents: retrying,
            onRetry: failed ? () => requests++ : null,
          ),
        ),
      ),
    );
    await show(loading: true);
    expect(find.text(loc.calendarLoadingEvents), findsOneWidget);
    expect(find.text(loc.retry), findsNothing);
    await show(failed: true, hasSnapshot: true);
    expect(find.text('Cached event'), findsOneWidget);
    expect(find.text(loc.calendarShowingPreviousEvents), findsOneWidget);
    final retry = find.widgetWithText(TextButton, loc.retry);
    final position = tester.getRect(retry);
    await tester.tap(retry);
    await show(loading: true, retrying: true, hasSnapshot: true);
    expect(tester.getRect(retry), position);
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    expect(find.text('Cached event'), findsOneWidget);
    expect(requests, 1);
  });

  testWidgets('month picker keeps draft and reads only the confirmed month', (
    tester,
  ) async {
    final month = DateTime(1995, 3);
    final today = ValueNotifier(DateTime(1995, 8, 12));
    final active = ValueNotifier(true);
    addTearDown(today.dispose);
    addTearDown(active.dispose);
    final selected = <DateTime>[];
    final loc = lookupAppLocalizations(const Locale('zh', 'TW'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'TW'),
        supportedLocales: const [Locale('zh', 'TW')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: CalendarTodayScope(
            notifier: today,
            child: CalendarAppBar(
              month: month,
              onPrevious: () {},
              onNext: () {},
              onToday: () {},
              onAdd: null,
              onSharing: null,
              firstYear: 1911,
              captureMonthScope: () =>
                  (changes: active, isCurrent: () => active.value),
              onMonthSelected: selected.add,
            ),
          ),
        ),
      ),
    );
    final label = find.text('${month.year}/3');
    expect(label, findsOneWidget);
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(loc.calendarChooseMonth), findsOneWidget);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp(loc.calendarBrowsingMonth)),
        findsWidgets,
      );
      expect(
        find.bySemanticsLabel(RegExp(loc.calendarThisMonth)),
        findsWidgets,
      );
    } finally {
      semantics.dispose();
    }
    for (var index = 1; index <= 12; index++) {
      expect(find.text('$index月'), findsOneWidget);
    }
    await tester.tap(find.byTooltip(loc.calendarNextYear));
    await tester.pumpAndSettle();
    expect(find.text('1996年'), findsOneWidget);
    await tester.tap(find.text('4月'));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    await tester.tap(label);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1995年'));
    await tester.pumpAndSettle();
    expect(find.byType(YearPicker), findsOneWidget);
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(selected, isEmpty);
    active.value = true;
    await tester.tap(label);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(loc.calendarBackToThisMonth));
    await tester.tap(find.text(loc.calendarBackToThisMonth));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    await tester.tap(find.text(loc.go));
    await tester.pumpAndSettle();
    expect(selected, [DateTime(1995, 8)]);
  });

  testWidgets('month picker fits narrow screens with larger text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dates = <DateTime>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(1.7)),
          child: child!,
        ),
        home: Scaffold(
          body: CalendarAppBar(
            month: DateTime(2026, 2),
            onPrevious: () {},
            onNext: () {},
            onToday: () {},
            onAdd: null,
            onSharing: null,
            onMonthSelected: dates.add,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Feb 2026'));
    await tester.pumpAndSettle();
    final december = find.text('Dec');
    await tester.ensureVisible(december);
    await tester.tap(december);
    await tester.pumpAndSettle();
    expect(dates, isEmpty);
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(dates, [DateTime(2026, 12)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared month pager follows swipes and direct month selection', (
    tester,
  ) async {
    final pager = CalendarMonthPageController(initialPage: 100);
    addTearDown(pager.dispose);
    final selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarMonthPager(
          controller: pager,
          onPageChanged: selected.add,
          itemBuilder: (_, index) => Center(child: Text('month $index')),
        ),
      ),
    );
    await tester.drag(find.byType(CalendarMonthPager), const Offset(-650, 0));
    await tester.pumpAndSettle();
    expect(selected, [101]);
    expect(find.text('month 101'), findsOneWidget);
    pager.showMonth(103);
    pager.showMonth(104);
    await tester.pumpAndSettle();
    expect(selected, [101]);
    expect(find.text('month 104'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'unrelated notifications retain body; data and month still update',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final now = DateTime.now();
      final month = DateTime(now.year, now.month);
      final model = ModelCalendar()..currentMonth = month;
      EventItem event(String name) =>
          EventItem(id: name, name: name, startDate: month);
      model.cacheMonthEvents(month, [event('Original')]);
      final auth = _Auth();
      final locale = ProviderLocale(locale: const Locale('en'));
      final controller = _Calendar(model, auth, locale);
      addTearDown(() {
        controller.dispose();
        auth.dispose();
        locale.dispose();
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ControllerAuth>.value(value: auth),
            ChangeNotifierProvider<ControllerCalendar>.value(value: controller),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PageCalendar(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final firstBody = tester.widget<CalendarBody>(find.byType(CalendarBody));
      expect(find.text('Original'), findsOneWidget);
      controller.status = (loading: true, failed: false);
      controller.signal();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Original'), findsOneWidget);
      controller.status = (loading: false, failed: true);
      controller.signal();
      await tester.pump();
      final loc = lookupAppLocalizations(const Locale('en'));
      expect(find.text(loc.calendarShowingPreviousEvents), findsOneWidget);
      await tester.tap(find.text(loc.retry));
      expect(controller.retries, 1);
      controller.status = (loading: false, failed: false);
      controller.signal();
      await tester.pump();
      expect(
        identical(
          firstBody,
          tester.widget<CalendarBody>(find.byType(CalendarBody)),
        ),
        true,
      );
      model.cacheMonthEvents(month, [event('Updated')]);
      controller.signal();
      await tester.pump();
      expect(find.text('Updated'), findsOneWidget);
      expect(find.text('Original'), findsNothing);
      await controller.goToMonth(month: DateTime(month.year, month.month + 1));
      controller.signal();
      await tester.pump();
      expect(
        tester.widget<WeekDayHeader>(find.byType(WeekDayHeader)).month,
        controller.currentMonth,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
