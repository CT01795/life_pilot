import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/apps/service_module.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_memory_browser_page.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/memory_trace/page_memory_base_event.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  String owner = 'one@example.com';
  bool local = true;
  @override
  String get currentAccount => owner;
  @override
  bool get accountVerificationBlocked => false;
  @override
  bool get isSysAdmin => false;
  @override
  DataStorageLocation get preferredStorage =>
      local ? DataStorageLocation.local : DataStorageLocation.cloud;
  @override
  bool get storesNewDataLocally => local;
}

class _Modules extends ServiceModule {
  bool pointsAllowed = false;

  @override
  Future<List<String>> loadModulesFromServer(
    String account, {
    bool force = false,
  }) async => [if (pointsAllowed) 'pointsRecord'];
}

class _Export implements ServiceExportPlatform {
  @override
  Future<String> exportFile(String filename, Uint8List bytes) =>
      throw StateError('No export expected');
}

class _Service extends ServiceEvent {
  int detailReads = 0;

  @override
  Future<EventItem> readMemoryDetail({
    required String owner,
    required DataStorageLocation storage,
    required String id,
  }) async {
    detailReads++;
    return EventItem(id: id, name: 'Full memory', account: owner);
  }

  final browserReads =
      <
        ({
          String owner,
          String? city,
          String keywords,
          DateTime? from,
          DateTime? to,
          int offset,
          int limit,
          Completer<MemoryBrowserPage> result,
        })
      >[];

  @override
  Future<MemoryBrowserPage> browseMemories({
    required String owner,
    required DataStorageLocation storage,
    required EventSearchLabels labels,
    required String keywords,
    DateTime? from,
    DateTime? to,
    String? city,
    Set<String>? cities,
    required int limit,
    required int offset,
  }) {
    final result = Completer<MemoryBrowserPage>();
    browserReads.add((
      owner: owner,
      city: city,
      keywords: keywords,
      from: from,
      to: to,
      offset: offset,
      limit: limit,
      result: result,
    ));
    return result.future;
  }
}

MemoryBrowserPage page(List<String> ids, {bool more = false}) => (
  events: <EventItem>[for (final id in ids) EventItem(id: id, name: id)],
  cities: const <String, int>{},
  total: ids.length,
  hasMore: more,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;
  late _Service service;
  late ControllerEvent controller;
  final now = DateTime(2026, 11, 27);
  setUp(() {
    auth = _Auth();
    service = _Service();
    controller = ControllerEvent(
      auth: auth,
      serviceEvent: service,
      serviceWeather: ServiceWeather(),
      modelEvent: ModelEvent(),
      tableName: TableNames.memoryTrace,
    );
  });
  tearDown(() {
    if (!controller.notifierDisposed) controller.dispose();
    auth.dispose();
  });

  testWidgets('changing account closes a new memory under sign-in', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ControllerAuth>.value(value: auth),
          ChangeNotifierProvider<ControllerEvent>.value(value: controller),
          Provider<ServiceExportPlatform>.value(value: _Export()),
          Provider<ServiceExportExcel>.value(value: ServiceExportExcel()),
        ],
        child: MaterialApp(
          navigatorKey: navigator,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MemoryGenericEventPage(controllerEvent: controller, auth: auth),
        ),
      ),
    );
    await tester.pump();
    service.browserReads.single.result.complete(page([]));
    await tester.pumpAndSettle();
    final editor = Completer<void>();
    final editing = controller.memoryEditorOpening.run(
      isCurrent: () => true,
      open: () => editor.future,
    );
    final add = tester
        .widget<IconButton>(
          find.byWidgetPredicate(
            (widget) => widget is IconButton && widget.tooltip == loc.eventAdd,
          ),
        )
        .onPressed!;
    add();
    await tester.pumpAndSettle();
    expect(find.byType(PageMemoryAdd), findsNothing);
    editor.complete();
    await editing;

    add();
    add();
    await tester.pumpAndSettle();
    expect(find.byType(PageMemoryAdd, skipOffstage: false), findsOneWidget);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(service.browserReads, hasLength(1));
    add();
    await tester.pumpAndSettle();
    expect(find.byType(PageMemoryAdd), findsOneWidget);
    navigator.currentState!.push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('Sign in again')),
      ),
    );
    await tester.pumpAndSettle();
    auth.owner = 'two@example.com';
    auth.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.byType(PageMemoryAdd, skipOffstage: false), findsNothing);
    expect(find.text('Sign in again'), findsOneWidget);
    expect(service.browserReads, hasLength(1));
  });

  testWidgets('search stays editable when the first memory page fails', (
    tester,
  ) async {
    controller.modelEvent.setSearchPanelVisible(true);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ControllerAuth>.value(value: auth),
          ChangeNotifierProvider<ControllerEvent>.value(value: controller),
          Provider<ServiceExportPlatform>.value(value: _Export()),
          Provider<ServiceExportExcel>.value(value: ServiceExportExcel()),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MemoryGenericEventPage(controllerEvent: controller, auth: auth),
        ),
      ),
    );
    await tester.pump();
    service.browserReads.last.result.completeError(
      StateError('First page unavailable'),
    );
    await tester.pumpAndSettle();
    final loc = lookupAppLocalizations(const Locale('en'));
    expect(find.text(loc.dashboardLoadFailed), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'museum');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(controller.modelEvent.searchFilter.keywords, 'museum');
    expect(service.browserReads, hasLength(2));
    service.browserReads.last.result.complete(page(['Museum result']));
    await tester.pumpAndSettle();
    expect(find.text('Museum result'), findsOneWidget);
  });

  testWidgets('selecting a city on the map keeps search and dates', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final from = DateTime(2025, 4, 12);
    final to = DateTime(2025, 4, 18);
    controller.restoreMemoryBrowse((
      keywords: 'museum',
      startDate: from,
      endDate: to,
      cities: const {},
      showSearch: false,
    ));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ControllerAuth>.value(value: auth),
          ChangeNotifierProvider<ControllerEvent>.value(value: controller),
          Provider<ServiceExportPlatform>.value(value: _Export()),
          Provider<ServiceExportExcel>.value(value: ServiceExportExcel()),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MemoryGenericEventPage(controllerEvent: controller, auth: auth),
        ),
      ),
    );
    await tester.pump();
    service.browserReads.single.result.complete((
      events: [EventItem(id: 'first', name: 'First memory')],
      cities: {'Singapore': 1},
      total: 1,
      hasMore: false,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.switchToMap));
    await tester.pumpAndSettle();
    expect(service.browserReads, hasLength(1));
    await tester.tap(find.widgetWithText(ListTile, 'Singapore'));
    await tester.pump();
    expect(service.browserReads, hasLength(2));
    final request = service.browserReads.last;
    expect(
      (request.city, request.keywords, request.from, request.to),
      ('Singapore', 'museum', from, to),
    );
    request.result.complete(page(['Singapore memory']));
    await tester.pumpAndSettle();
    expect(find.text('Singapore memory'), findsOneWidget);
    expect(find.text(loc.memoryMapCities), findsNothing);
  });

  testWidgets(
    'a retained memory opens during refresh and closes on account change',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final grants = _Modules();
      final modules = ControllerPageMain(
        auth: auth,
        loc: loc,
        initialLocale: const Locale('en'),
        serviceModule: grants,
      );
      addTearDown(modules.dispose);
      final first = controller.loadEvents();
      service.browserReads.last.result.complete(page(['Preview memory']));
      await first;
      final refresh = controller.loadEvents(force: true);
      expect(controller.isLoadingEvents, isTrue);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ControllerEvent>.value(value: controller),
            ChangeNotifierProvider<ControllerAuth>.value(value: auth),
            ChangeNotifierProvider<ControllerPageMain>.value(value: modules),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WidgetsMemoryList(
                auth: auth,
                filteredEvents: controller.memoryBrowserEvents,
                controllerEvent: controller,
              ),
            ),
          ),
        ),
      );
      expect(find.byTooltip(loc.pointsRecord), findsNothing);
      await tester.tap(find.byTooltip(loc.moreActions));
      await tester.pump();
      expect(find.byTooltip(loc.pointsRecord), findsNothing);
      grants.pointsAllowed = true;
      await modules.refreshModules();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byTooltip(loc.pointsRecord), findsOneWidget);
      await tester.tap(find.text('Preview memory'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(service.detailReads, 1);
      expect(find.byType(WidgetsMemoryDialog), findsOneWidget);
      final detailCard = find.descendant(
        of: find.byType(WidgetsMemoryDialog),
        matching: find.byTooltip(loc.moreActions),
      );
      final detail = find.byType(WidgetsMemoryDialog);
      final openPoints = tester.widget<WidgetsMemoryDialog>(detail).onPoints!;
      grants.pointsAllowed = false;
      await modules.refreshModules();
      // A callback captured before the rebuild must recheck current grants.
      openPoints();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<WidgetsMemoryDialog>(detail).onPoints, isNull);
      expect(find.byTooltip(loc.pointsRecord), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(detailCard);
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.edit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(PageMemoryAdd), findsOneWidget);
      expect(service.detailReads, 1);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(WidgetsMemoryDialog), findsOneWidget);
      await tester.tap(detailCard);
      await tester.pumpAndSettle();
      expect(find.text(loc.edit), findsOneWidget);
      auth.owner = 'two@example.com';
      auth.notifyListeners();
      service.browserReads.last.result.complete(page(['Old response']));
      await refresh;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(WidgetsMemoryDialog), findsNothing);
      expect(find.text(loc.edit), findsNothing);
      expect(controller.memoryBrowserEvents, isEmpty);
    },
  );

  test(
    'account change discards old results without blocking the new browse',
    () async {
      final old = controller.loadEvents();
      auth.owner = 'two@example.com';
      auth.notifyListeners();
      final fresh = controller.loadEvents();
      expect(service.browserReads.last.owner, 'two@example.com');
      service.browserReads.last.result.complete(page(['new']));
      await fresh;
      service.browserReads.first.result.complete(page(['old']));
      await old;
      expect(controller.memoryBrowserEvents.single.id, 'new');
    },
  );

  test(
    'failed continuation is retryable and refresh keeps loaded range',
    () async {
      final first = controller.loadEvents();
      service.browserReads.last.result.complete(
        page(List.generate(12, (i) => 'first-$i'), more: true),
      );
      await first;
      final append = controller.loadMoreMemoryEvents();
      expect(controller.memoryPaging.loading, isTrue);
      final failure = StateError('retry');
      service.browserReads.last.result.completeError(failure);
      await append;
      expect(controller.memoryPaging.failed, isTrue);
      expect(controller.hasLoadEventsError, isFalse);
      expect(controller.memoryBrowserEvents, hasLength(12));
      final retry = controller.loadMoreMemoryEvents();
      expect(controller.memoryPaging.failed, isFalse);
      expect(service.browserReads.last.offset, 12);
      service.browserReads.last.result.complete(page(['last']));
      await retry;
      final refresh = controller.loadEvents(force: true);
      expect(controller.memoryPaging.loading, isFalse);
      expect(controller.memoryPaging.enabled, isFalse);
      final reads = service.browserReads.length;
      await controller.loadMoreMemoryEvents();
      expect(service.browserReads, hasLength(reads));
      expect(service.browserReads.last.offset, 0);
      expect(service.browserReads.last.limit, 13);
      expect(controller.memoryBrowserEvents, hasLength(13));
      service.browserReads.last.result.complete(
        page(List.generate(13, (i) => 'fresh-$i')),
      );
      await refresh;
      expect(controller.memoryBrowserEvents, hasLength(13));
    },
  );

  test(
    'manual refresh preserves a city even when its last row is gone',
    () async {
      controller.selectMemoryCity('台中');
      final first = controller.loadEvents();
      service.browserReads.last.result.complete((
        events: [EventItem(id: 'one', name: 'one', startDate: now)],
        cities: {'台中': 1},
        total: 1,
        hasMore: false,
      ));
      await first;
      final refresh = controller.refreshMemory();
      expect(service.browserReads.last.city, '台中');
      service.browserReads.last.result.complete(page([]));
      await refresh;
      expect(controller.memoryCity, '台中');
      expect(controller.memoryBrowserEvents, isEmpty);
      expect(service.browserReads, hasLength(2));
    },
  );

  test(
    'reopening restores filters but not data from another storage scope',
    () async {
      final main = ControllerPageMain(
        auth: auth,
        initialLocale: const Locale('en'),
        loc: lookupAppLocalizations(const Locale('en')),
        serviceModule: _Modules(),
      );
      addTearDown(main.dispose);
      final originalScope = main.memoryBrowse.scope;
      final filter = (
        keywords: 'trip',
        startDate: now,
        endDate: now.add(const Duration(days: 1)),
        cities: const {'台中'},
        showSearch: true,
      );
      main.rememberMemoryBrowse(originalScope, filter);
      controller.restoreMemoryBrowse(main.memoryBrowse.selection!);
      final load = controller.loadEvents();
      expect(service.browserReads.single.city, '台中');
      expect(controller.searchController.text, 'trip');
      service.browserReads.single.result.complete(page([]));
      await load;
      expect(controller.memoryBrowseSelection.cities, filter.cities);
      expect(controller.memoryBrowseSelection.keywords, filter.keywords);
      expect(controller.memoryBrowseSelection.startDate, filter.startDate);
      expect(controller.memoryBrowseSelection.endDate, filter.endDate);
      expect(controller.memoryBrowseSelection.showSearch, filter.showSearch);
      expect(controller.memoryBrowserEvents, isEmpty);
      expect(service.browserReads, hasLength(1));

      auth.local = false;
      auth.notifyListeners();
      expect(main.memoryBrowse.selection, isNull);
      expect(controller.searchController.text, isEmpty);
      auth.local = true;
      auth.notifyListeners();
      main.rememberMemoryBrowse(originalScope, filter);
      expect(main.memoryBrowse.selection, isNull);
    },
  );

  test('duplicate load more does not issue a second request', () async {
    final first = controller.loadEvents();
    service.browserReads.last.result.complete(page(['first'], more: true));
    await first;
    final append = controller.loadMoreMemoryEvents();
    await controller.loadMoreMemoryEvents();
    expect(service.browserReads, hasLength(2));
    service.browserReads.last.result.complete(page(['older']));
    await append;
    expect(controller.memoryBrowserEvents, hasLength(2));
  });

  test(
    'memory browser keeps full counts when selecting a city and paging',
    () async {
      controller.configureMemoryBrowser((
        free: 'Free',
        pay: 'Pay',
        indoor: 'Indoor',
        outdoor: 'Outdoor',
      ));
      MemoryBrowserPage browserPage(
        String id, {
        bool count = true,
        bool more = false,
      }) => (
        events: <EventItem>[
          EventItem(
            id: id,
            name: id,
            startDate: id == 'next' ? DateTime(2026, 11, 26) : now,
          ),
        ],
        cities: count
            ? <String, int>{'台北': 2, '台中': 15}
            : const <String, int>{},
        total: count ? 17 : 0,
        hasMore: more,
      );
      final first = controller.loadEvents();
      service.browserReads.single.result.complete(
        browserPage('first', more: true),
      );
      await first;
      expect(controller.memoryMatchCount, 17);

      final obsolete = controller.loadMoreMemoryEvents();
      expect(service.browserReads.last.offset, 1);
      controller.selectMemoryCity('台中');
      final reset = controller.loadEvents();
      expect(service.browserReads.last.city, '台中');
      expect(service.browserReads.last.offset, 0);
      service.browserReads.last.result.complete(
        browserPage('taichung', more: true),
      );
      await reset;
      service.browserReads[1].result.complete(
        browserPage('obsolete', count: false),
      );
      await obsolete;
      expect(controller.memoryBrowserEvents.single.id, 'taichung');
      final more = controller.loadMoreMemoryEvents();
      service.browserReads.last.result.complete(
        browserPage('next', count: false),
      );
      await more;
      expect(controller.memoryBrowserEvents.map((event) => event.id), [
        'taichung',
        'next',
      ]);
      expect(controller.memoryCityCounts, {'台北': 2, '台中': 15});
      expect(controller.memoryMatchCount, 17);

      final refreshed = controller.refreshMemory();
      expect(service.browserReads.last.city, '台中');
      service.browserReads.last.result.complete((
        events: <EventItem>[],
        cities: <String, int>{'台北': 2},
        total: 2,
        hasMore: false,
      ));
      await refreshed;
      expect(controller.memoryCity, '台中');
      expect(controller.memoryBrowserEvents, isEmpty);
    },
  );
}
