import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/offline_network_boundary.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/service/session_aware_http_client.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const a = 'alice@example.test';
  const b = 'bob@example.test';
  const aPin = '12345678';
  const bPin = '23456789';
  late Database db;
  late LocalDataStore store;
  late RepositoryOfflineProfiles profiles;
  late ControllerOfflineAccess access;
  late DateTime clock;

  setUp(() async {
    db = await databaseFactoryMemory.openDatabase('offline-test.db');
    store = LocalDataStore.withDatabase(db);
    clock = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
    profiles = RepositoryOfflineProfiles(store, clock: () => clock);
    access = ControllerOfflineAccess(profiles);
    await store.setPreferredLocation(a, DataStorageLocation.local);
    await store.setPreferredLocation(b, DataStorageLocation.local);
  });

  tearDown(() async {
    access.dispose();
    await db.close();
    await databaseFactoryMemory.deleteDatabase('offline-test.db');
  });

  Future<void> enroll(
    String account,
    String pin, {
    DateTime? end,
    String? userId,
  }) => profiles.enroll(
    account: account,
    userId: userId ?? 'id:$account',
    pin: pin,
    planEnd: end,
    isCurrent: () => true,
  );

  test(
    'each PIN unlocks only its own local records; old editors stop working',
    () async {
      await enroll(a, aPin);
      await enroll(b, bPin);
      expect((await profiles.available()).map((p) => p.account), [a, b]);
      expect((await store.offlineProfileRow(a))!.values, isNot(contains(aPin)));
      expect(await access.unlock(a, bPin), isFalse);
      expect(await access.unlock(a, aPin), isTrue);
      final alice = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      store.setCreateAllowed(a, false); // No server session/plan is loaded.
      await alice.save(OfflineRecordKind.calendar, {'name': 'Alice schedule'});
      await alice.save(OfflineRecordKind.accounting, {
        'account': 'Wallet',
        'main_currency': 'TWD',
      });
      final wallet =
          (await alice.read(OfflineRecordKind.accounting)).single['id']
              as String;
      await alice.save(OfflineRecordKind.accountingEntry, {
        'description': 'Cash',
        'date': '2026-12-01T00:00:00Z',
        'value': 35,
        'currency': 'TWD',
      }, parentId: wallet);
      expect(
        (await alice.read(
          OfflineRecordKind.accountingEntry,
          parentId: wallet,
        )).single['value'],
        35,
      );
      access.lock();
      expect(await access.unlock(b, bPin), isTrue);
      final bob = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      expect(await bob.read(OfflineRecordKind.calendar), isEmpty);
      await expectLater(
        alice.read(OfflineRecordKind.calendar),
        throwsStateError,
      );
      await expectLater(
        alice.save(OfflineRecordKind.calendar, {'name': 'Stale write'}),
        throwsStateError,
      );
      await expectLater(
        bob.save(OfflineRecordKind.accountingEntry, {
          'value': 40,
        }, parentId: wallet),
        throwsStateError,
      );
      await bob.save(OfflineRecordKind.memories, {'name': 'Bob memory'});
      expect(
        (await store.list(
          owner: a,
          resource: 'calendar_events',
        )).single['name'],
        'Alice schedule',
      );
      expect(await store.list(owner: a, resource: 'memory_trace'), isEmpty);
    },
  );

  test(
    'paid expiration, rollback of clock and switching to cloud fail closed',
    () async {
      final end = clock.add(const Duration(hours: 1));
      await enroll(a, aPin, end: end);
      expect((await profiles.available()).single.expiresAt, end);
      clock = clock.subtract(const Duration(minutes: 1));
      expect(await profiles.unlock(a, aPin), isNull);
      clock = end;
      expect(await profiles.unlock(a, aPin), isNull);
      await enroll(b, bPin);
      await store.setPreferredLocation(b, DataStorageLocation.cloud);
      expect(await profiles.unlock(b, bPin), isNull);
      expect(await profiles.available(), isEmpty);
    },
  );

  test(
    'failed attempts persist and a revoked account cannot unlock or rebind its email',
    () async {
      await enroll(a, aPin);
      for (var i = 0; i < 5; i++) {
        expect(await profiles.unlock(a, bPin), isNull);
      }
      final restored = RepositoryOfflineProfiles(store, clock: () => clock);
      expect(await restored.unlock(a, aPin), isNull);
      clock = clock.add(const Duration(minutes: 16));
      expect(await access.unlock(a, aPin), isTrue);
      access.verify = (_) async => OfflineRecheck.revoked;
      await access.recheck();
      expect(access.active, isNull);
      expect(await profiles.unlock(a, aPin), isNull);
      await expectLater(
        enroll(a, bPin, userId: 'new-account-id'),
        throwsStateError,
      );
    },
  );

  test(
    'reconnection requires an online sign-in and does not revoke a valid profile',
    () async {
      await enroll(a, aPin);
      access.verify = (_) async => OfflineRecheck.signInRequired;
      expect(await access.unlock(a, aPin), isFalse);
      expect(access.onlineSignInRequired, isTrue);
      expect((await profiles.available()).single.account, a);
      access.verify = (_) async => OfflineRecheck.unavailable;
      expect(await access.unlock(a, aPin), isTrue);
      expect(await store.offlineRequiresOnlineSignIn(), isTrue);
      await access.recheck();
      expect(access.active?.account, a);
      access.verify = (_) async => OfflineRecheck.verified;
      await access.recheck();
      expect(access.active, isNull);
      expect((await profiles.available()).single.account, a);
    },
  );

  test(
    'forced recheck supersedes a running read and coalesces its retry',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final entered = Completer<void>();
      final firstOutcome = Completer<OfflineRecheck>();
      var reads = 0;
      access.verify = (_) async {
        if (++reads == 1) {
          entered.complete();
          return firstOutcome.future;
        }
        return OfflineRecheck.unavailable;
      };
      final first = access.recheck();
      await entered.future;
      final forced = access.recheck(force: true);
      expect(access.recheck(force: true), same(forced));
      firstOutcome.complete(OfflineRecheck.verified);
      await Future.wait([first, forced]);
      expect(reads, 2);
      expect(access.active?.account, a);
    },
  );

  test(
    'late revocation locks old access without erasing a replaced enrollment',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final entered = Completer<void>();
      final outcome = Completer<OfflineRecheck>();
      access.verify = (_) {
        entered.complete();
        return outcome.future;
      };
      final request = access.recheck();
      await entered.future;
      await enroll(a, bPin);
      outcome.complete(OfflineRecheck.revoked);
      await request;
      expect(access.active, isNull);
      expect((await profiles.unlock(a, bPin))?.account, a);
    },
  );

  test(
    'offline previews backfill old rows and keep large fields in the detail',
    () async {
      const records = 'records';
      final legacy = stringMapStoreFactory.store(records);
      final largeImage = List.filled(4096, 'ab').join();
      await db.transaction((txn) async {
        for (var i = 0; i < 66; i++) {
          final id = i.toString().padLeft(3, '0');
          await legacy.record('$a::memory_trace::$id').put(txn, {
            'owner': a,
            'resource': 'memory_trace',
            'id': id,
            'updated_at': '2025-01-01T00:00:00.000Z',
            'data': {
              'id': id,
              'name': 'Legacy $id',
              'start_date': '2026-12-01',
              'description': 'Private note',
              'master_graph_url': largeImage,
              'sub_events': [
                {'name': 'Child'},
              ],
            },
          });
        }
      });
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final controller = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final first = await controller.read(OfflineRecordKind.memories);
      final next = await controller.read(
        OfflineRecordKind.memories,
        offset: 40,
      );
      expect(first, hasLength(41));
      expect(next, hasLength(26));
      expect(first.first, {
        'id': '000',
        'name': 'Legacy 000',
        'start_date': '2026-12-01',
      });
      expect(next.last['id'], '065');
      final detail = await controller.readDetail(
        OfflineRecordKind.memories,
        '000',
      );
      expect(detail['master_graph_url'], largeImage);
      expect(detail['description'], 'Private note');
      expect(detail['sub_events'], [
        {'name': 'Child'},
      ]);
      await controller.save(OfflineRecordKind.memories, {
        'name': 'Edited',
      }, id: '000');
      expect(
        (await controller.readDetail(
          OfflineRecordKind.memories,
          '000',
        ))['master_graph_url'],
        largeImage,
      );
      expect(
        (await controller.read(OfflineRecordKind.memories)).any(
          (row) =>
              row['id'] == '000' &&
              row['name'] == 'Edited' &&
              !row.containsKey('description'),
        ),
        isTrue,
      );
      await controller.delete(OfflineRecordKind.memories, '000');
      expect(
        (await controller.read(
          OfflineRecordKind.memories,
        )).any((row) => row['id'] == '000'),
        isFalse,
      );
      await store.deleteAllRecords(owner: a);
      expect(await controller.read(OfflineRecordKind.memories), isEmpty);
    },
  );

  test('offline transport permits only account revalidation', () async {
    final paths = <String>[];
    final client = SessionAwareHttpClient(
      inner: MockClient((request) async {
        paths.add(request.url.path);
        return http.Response('{}', 200);
      }),
    );
    addTearDown(client.close);
    OfflineNetworkBoundary.active = true;
    addTearDown(() => OfflineNetworkBoundary.active = false);
    final endpoint = Uri.parse('https://example.test');
    await expectLater(
      client.get(endpoint.resolve('/rest/v1/calendar_events')),
      throwsA(isA<http.ClientException>()),
    );
    await expectLater(
      client.post(endpoint.resolve('/functions/v1/life-pilot-services')),
      throwsA(isA<http.ClientException>()),
    );
    await client.get(endpoint.resolve('/auth/v1/user'));
    await client.post(
      endpoint.resolve('/rest/v1/rpc/is_my_life_pilot_account_disabled'),
    );
    expect(paths, [
      '/auth/v1/user',
      '/rest/v1/rpc/is_my_life_pilot_account_disabled',
    ]);
  });
}
