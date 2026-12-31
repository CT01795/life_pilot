import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_load_policy.dart';
import 'package:life_pilot/event/model_memory_browser_page.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/l10n/app_localizations_en.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/service_weather.dart';

class _Auth extends ControllerAuth {
  String account = 'one@example.com';
  bool local = false;
  @override
  String get currentAccount => account;
  @override
  bool get isSysAdmin => false;
  @override
  bool get storesNewDataLocally => local;
  @override
  DataStorageLocation get preferredStorage =>
      local ? DataStorageLocation.local : DataStorageLocation.cloud;
}

class _Read {
  _Read(this.offset, this.active);
  final int offset;
  final bool Function()? active;
  final done = Completer<List<EventItem>>();
}

class _Service extends ServiceEvent {
  final reads = <_Read>[];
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
  }) async {
    final events =
        await getEvents(
          tableName: TableNames.memoryTrace,
          limit: limit,
          offset: offset,
        ) ??
        const <EventItem>[];
    return (
      events: events,
      cities: const <String, int>{},
      total: events.length,
      hasMore: false,
    );
  }

  @override
  Future<List<EventItem>?> getEvents({
    required String tableName,
    DateTime? dateS,
    DateTime? dateE,
    String? id,
    String? inputUser,
    DataStorageLocation? storageLocation,
    int? limit,
    int offset = 0,
    bool Function()? shouldContinue,
  }) {
    final read = _Read(offset, shouldContinue);
    reads.add(read);
    return read.done.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final table in [
    TableNames.recommendEvents,
    TableNames.recommendPlaces,
  ]) {
    group(table, () {
      late _Auth auth;
      late _Service service;
      late ControllerEvent c;
      final loc = AppLocalizationsEn();
      final size = ModelEventLoadPolicy.forTable(table).cloudPageSize;
      List<EventItem> rows(String prefix) => List.generate(
        size + 1,
        (i) => EventItem(
          id: '$prefix-$i',
          name: '$prefix-$i',
          startDate: DateTime.now(),
        ),
      );
      Future<void> more() => c.loadMoreRecommendedEvents();
      bool loadingMore() => c.isLoadingMoreEvents;
      setUp(() {
        auth = _Auth();
        service = _Service();
        c = ControllerEvent(
          auth: auth,
          serviceEvent: service,
          serviceWeather: ServiceWeather(),
          modelEvent: ModelEvent(),
          tableName: table,
        );
      });
      tearDown(() {
        if (!c.notifierDisposed) c.dispose();
        for (final read in service.reads) {
          if (!read.done.isCompleted) read.done.complete([]);
        }
        auth.dispose();
      });
      Future<void> seed() async {
        final initial = c.loadEvents();
        service.reads.last.done.complete(rows('seed'));
        await initial;
      }

      test(
        'refresh and append failures preserve cards and resume the same page',
        () async {
          await seed();
          final firstAppend = more();
          expect(service.reads.last.offset, size);
          service.reads.last.done.complete(rows('second'));
          await firstAppend;
          final retained = c
              .getFilteredEvents(loc)
              .map((row) => row.id)
              .toList();

          final failedAppend = more();
          expect(service.reads.last.offset, size * 2);
          service.reads.last.done.completeError(
            StateError('next page unavailable'),
          );
          await failedAppend;
          expect(c.recommendedPageFailed, isTrue);
          expect(c.hasLoadEventsError, isFalse);

          final failedRefresh = c.loadEvents(force: true);
          expect(service.reads.last.offset, 0);
          service.reads.last.done.completeError(
            StateError('refresh unavailable'),
          );
          await failedRefresh;
          expect(c.hasLoadEventsError, isTrue);
          expect(c.recommendedPageFailed, isTrue);
          expect(c.getFilteredEvents(loc).map((row) => row.id), retained);

          final retry = more();
          expect(service.reads.last.offset, size * 2);
          service.reads.last.done.complete(rows('third').take(1).toList());
          await retry;
          expect(c.recommendedPageFailed, isFalse);
          expect(c.hasMoreEvents, isFalse);
          expect(c.findEventById('third-0'), isNotNull);
        },
      );

      test(
        'forced reload during an active read queues one fresh read',
        () async {
          final initial = c.loadEvents();
          final forced = List.generate(4, (_) => c.loadEvents(force: true));
          expect(service.reads, hasLength(1));

          service.reads.first.done.complete(rows('stale'));
          await initial;
          await Future<void>.delayed(Duration.zero);
          expect(service.reads, hasLength(2));

          service.reads.last.done.complete(rows('fresh'));
          await Future.wait(forced);
          expect(
            c
                .getFilteredEvents(loc)
                .every((event) => event.id.startsWith('fresh')),
            isTrue,
          );
        },
      );

      test('queued refresh cannot reload after changing account', () async {
        final initial = c.loadEvents();
        final queued = c.loadEvents(force: true);
        final old = service.reads.single;
        auth.account = 'new@example.com';
        auth.notifyListeners();
        final fresh = c.loadEvents();
        expect(service.reads, hasLength(2));
        service.reads.last.done.complete(rows('fresh'));
        await fresh;
        old.done.complete(rows('old'));
        await initial;
        await queued;
        expect(service.reads, hasLength(2));
        expect(c.findEventById('fresh-0'), isNotNull);
        expect(c.findEventById('old-0'), isNull);
      });

      for (final fails in [false, true]) {
        for (final finishesFirst in [false, true]) {
          test(
            'reload supersedes paging (failure=$fails, old first=$finishesFirst)',
            () async {
              await seed();
              final old = more();
              final oldRead = service.reads.last;
              final fresh = c.loadEvents();
              final freshRead = service.reads.last;
              expect(oldRead.active!(), isFalse);
              expect(freshRead.active!(), isTrue);
              expect(c.isLoadingMoreEvents, isFalse);
              void finishOld() {
                if (fails) {
                  oldRead.done.completeError(StateError('obsolete'));
                } else {
                  oldRead.done.complete(rows('old'));
                }
              }

              if (finishesFirst) {
                finishOld();
                await old;
                expect(c.isLoadingEvents, isTrue);
              }
              freshRead.done.complete(rows('fresh'));
              await fresh;
              if (!finishesFirst) {
                finishOld();
                await old;
              }
              expect(c.getFilteredEvents(loc).length, size);
              expect(
                c.getFilteredEvents(loc).every((e) => e.id.startsWith('fresh')),
                isTrue,
              );
              expect(c.isLoadingEvents, isFalse);
              expect(loadingMore(), isFalse);
              final next = more();
              expect(service.reads.last.offset, size);
              service.reads.last.done.complete(rows('next'));
              await next;
              expect(c.getFilteredEvents(loc).length, size * 2);
            },
          );
        }
      }
      test(
        'full loading blocks a duplicate first-page paging request',
        () async {
          final initial = c.loadEvents();
          await more();
          expect(service.reads.length, 1);
          service.reads.single.done.complete(rows('initial'));
          await initial;
        },
      );
      test(
        'current paging failure keeps rows and retries the same offset',
        () async {
          await seed();
          final oldRows = c.getFilteredEvents(loc);
          final failed = more();
          final offset = service.reads.last.offset;
          service.reads.last.done.completeError(StateError('offline'));
          await failed;
          expect(c.getFilteredEvents(loc), oldRows);
          expect(c.recommendedPageFailed, isTrue);
          expect(loadingMore(), isFalse);
          final retry = more();
          expect(service.reads.last.offset, offset);
          service.reads.last.done.complete(rows('retry'));
          await retry;
          expect(c.recommendedPageFailed, isFalse);
        },
      );
      for (final change in ['account', 'storage']) {
        for (final paging in [false, true]) {
          test(
            '$change during ${paging ? 'paging' : 'initial'} notification sends no stale read',
            () async {
              if (paging) await seed();
              final count = service.reads.length;
              var changed = false;
              c.addListener(() {
                if (changed) return;
                changed = true;
                if (change == 'account') {
                  auth.account = 'other@example.com';
                } else {
                  auth.local = true;
                }
                auth.notifyListeners();
              });
              await (paging ? more() : c.loadEvents());
              expect(service.reads.length, count);
              expect(c.getFilteredEvents(loc), isEmpty);
            },
          );
        }
      }
      test('disposed controller never starts reads', () async {
        c.dispose();
        await c.loadEvents();
        await more();
        expect(service.reads, isEmpty);
      });
    });
  }
}
