import 'dart:async';
import 'package:life_pilot/game/repository_versioned_game_catalog.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/repository_cloud_transfer_export.dart';
import 'package:life_pilot/local_storage/service_local_data_transfer.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_family_handbook_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';

Future<void> login(SupabaseClient c, String email, {bool admin = false}) =>
    c.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token-$email',
        'token_type': 'bearer',
        'user': {
          'id': email,
          'email': email,
          'app_metadata': {if (admin) 'role': 'admin'},
          'user_metadata': {},
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
Map<String, dynamic> record(int i, {String table = 'memory_trace'}) => {
  'table_name': table,
  'record': {
    'id': 'id$i',
    'master_graph_url': 'Zm9v',
    'sub_events': [
      {'name': 'child'},
    ],
    'value': 23.4567,
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late Database db;
  late LocalDataStore store;
  late List<http.Request> requests;
  late List<Map<String, dynamic>> rows;
  var cap = 1000, sequence = 0;
  var failSecond = false,
      deleteLost = false,
      deleteMismatch = false,
      switchSecond = false;
  List<dynamic>? deletedPayload;
  String? catalogVersion;
  bool restoreEnabled = false;
  bool trackCloudState = false;
  List<dynamic>? restoredPayload;
  setUp(() async {
    requests = [];
    rows = [record(1), record(2), record(3)];
    cap = 1000;
    failSecond = false;
    deleteLost = false;
    deleteMismatch = false;
    switchSecond = false;
    deletedPayload = null;
    catalogVersion = '1';
    restoreEnabled = false;
    trackCloudState = false;
    restoredPayload = null;
    db = await databaseFactoryMemory.openDatabase('transfer-$sequence');
    sequence++;
    store = LocalDataStore.withDatabase(db);
    client = SupabaseClient(
      'https://example.supabase.co',
      'key',
      httpClient: MockClient((request) async {
        requests.add(request);
        Object? body;
        final path = request.url.path;
        if (path.endsWith('/get_my_cloud_transfer_setup')) {
          if (catalogVersion == null) {
            return http.Response(
              '{"code":"PGRST202","message":"missing"}',
              404,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }
          final sent = (jsonDecode(request.body) as Map)['p_catalog_version'];
          body = {
            'catalog_version': catalogVersion,
            'game_rows': sent == catalogVersion
                ? null
                : [
                    {
                      'id': 'game-$catalogVersion',
                      'game_type': 'test',
                      'game_name': 'test',
                      'level': 1,
                    },
                  ],
            'dashboard_setting': {
              'account': client.auth.currentUser?.email,
              'language': 'en',
            },
          };
        } else if (restoreEnabled &&
            path.endsWith('/restore_local_personal_records_with_retention')) {
          restoredPayload = jsonDecode(request.body)['p_records'] as List;
          if (trackCloudState) {
            rows.addAll(restoredPayload!.cast<Map<String, dynamic>>());
          }
          body = {
            'restored_count': restoredPayload!.length,
            'input_count': restoredPayload!.length,
            'omitted_answer_count': 0,
          };
        } else if (path.endsWith('/get_my_cloud_answer_retention') ||
            path.endsWith('/restore_local_personal_records_with_retention')) {
          return http.Response(
            '{"code":"PGRST202","message":"missing"}',
            404,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        } else if (path.endsWith('/export_my_cloud_data_for_local_page')) {
          final after = jsonDecode(request.body)['p_after'] as Map?;
          final offset = after == null
              ? 0
              : 1 +
                    rows.indexWhere(
                      (row) =>
                          row['table_name'] == after['table_name'] &&
                          (row['record'] as Map)['id'].toString() ==
                              after['id'],
                    );
          if (after != null && failSecond) {
            throw TimeoutException('read failed');
          }
          if (after != null && switchSecond) {
            await login(client, 'two@example.com');
          }
          final page = rows.skip(offset).take(cap).toList();
          body = {
            'rows': page,
            'next_cursor': offset + page.length < rows.length
                ? {
                    'table_name': page.last['table_name'],
                    'id': (page.last['record'] as Map)['id'].toString(),
                  }
                : null,
          };
        } else if (path.endsWith(
          '/delete_cloud_records_and_revoke_shares_after_local_copy',
        )) {
          deletedPayload = jsonDecode(request.body)['p_records'] as List;
          if (deleteLost) throw TimeoutException('response lost after commit');
          if (trackCloudState) {
            rows.removeWhere(
              (row) => deletedPayload!.any(
                (item) =>
                    item['table_name'] == row['table_name'] &&
                    item['id'] == row['record']['id'],
              ),
            );
          }
          body = deletedPayload!.length - (deleteMismatch ? 1 : 0);
        } else {
          throw StateError('Unexpected request: $path');
        }
        return http.Response(
          jsonEncode(body),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await login(client, 'one@example.com');
  });
  tearDown(() async {
    await client.dispose();
    await db.close();
  });
  ServiceLocalDataTransfer service() =>
      ServiceLocalDataTransfer(client: client, store: store);
  Future<List<Map<String, dynamic>>> local([
    String owner = 'one@example.com',
  ]) => store.list(owner: owner, resource: 'memory_trace');

  for (final handbookLocation in FamilyStorage.values) {
    test(
      'owner ordinary data round-trip and PIN leave handbook in $handbookLocation',
      () async {
        const owner = FamilyHandbookAccess.account;
        const pin = '12345678';
        const cloudMemory = 'synthetic-memory';
        const cloudEvent = 'synthetic-event';
        rows = [
          {
            'table_name': 'calendar_events',
            'record': {
              'id': cloudEvent,
              'account': owner,
              'name': 'Synthetic calendar event',
              'start_date': '2026-12-30',
              'country': 'TW',
            },
          },
          {
            'table_name': 'memory_trace',
            'record': {
              'id': cloudMemory,
              'account': owner,
              'name': 'Synthetic memory',
              'description': 'Synthetic body',
              'country': 'TW',
            },
          },
        ];
        restoreEnabled = true;
        trackCloudState = true;
        await login(client, owner, admin: true);
        requests.clear();

        final deviceHandbook = RepositoryFamilyDevice(
          Future.value(db),
          'synthetic-handbook-device',
        );
        final cloudDb = await newDatabaseFactoryMemory().openDatabase(
          'handbook-cloud',
        );
        addTearDown(cloudDb.close);
        final cloudHandbook = RepositoryFamilyDevice(
          Future.value(cloudDb),
          'synthetic-handbook-cloud',
        );
        final activeHandbook = handbookLocation == FamilyStorage.device
            ? deviceHandbook
            : cloudHandbook;
        final otherHandbook = handbookLocation == FamilyStorage.device
            ? cloudHandbook
            : deviceHandbook;
        final envelope = <String, dynamic>{
          'header': {
            'vault': 'synthetic-vault',
            'version': 'v1',
            'salt': 'fixture',
            'proof': 'fixture',
          },
          'entries': [
            {
              'id': 'handbook-entry',
              'version': 'entry-v1',
              'index': 'fixture-index',
              'body': 'fixture-body',
            },
          ],
        };
        expect(await activeHandbook.replace(null, envelope, () {}), isTrue);
        await deviceHandbook.write(handbookLocation, () {});
        final preference = await deviceHandbook.read();
        Future<void> expectHandbookUntouched() async {
          expect(await deviceHandbook.read(), preference);
          expect(await activeHandbook.snapshot(), envelope);
          expect(await otherHandbook.snapshot(), isNull);
          expect(
            requests.map((r) => r.url.path),
            everyElement(isNot(contains('family_handbook'))),
          );
        }

        await store.setPreferredLocation(owner, DataStorageLocation.cloud);
        final downloaded = await service().moveCloudToLocal(owner);
        expect(downloaded.succeeded, isTrue, reason: downloaded.failureReason);
        expect(downloaded.moved, 2);
        expect(rows, isEmpty);
        expect(deletedPayload, [
          {'table_name': 'calendar_events', 'id': cloudEvent},
          {'table_name': 'memory_trace', 'id': cloudMemory},
        ]);
        expect((await local(owner)).single['description'], 'Synthetic body');
        await expectHandbookUntouched();

        // Same preference change and grants as the eligible personal workspace.
        await store.setPreferredLocation(owner, DataStorageLocation.local);
        final profiles = RepositoryOfflineProfiles(store);
        final access = ControllerOfflineAccess(profiles);
        addTearDown(access.dispose);
        await profiles.enroll(
          account: owner,
          userId: owner,
          pin: pin,
          planEnd: null,
          modules: {
            OfflineProfile.familyHandbook: null,
            'pointsRecord': null,
            'game': null,
          },
          isCurrent: () => true,
        );
        final beforeOffline = requests.length;
        expect(await access.unlock(owner, pin), isTrue);
        final profile = access.active!;
        expect(profile.isFamilyHandbookOnly, isFalse);
        expect(profile.allowsModule(OfflineProfile.familyHandbook), isTrue);
        final offline = ControllerOfflineRecords(access, profile);
        addTearDown(offline.dispose);
        final memory = await offline.readEventDetail(
          OfflineRecordKind.memories,
          cloudMemory,
        );
        expect(memory.name, 'Synthetic memory');
        expect(memory.description, 'Synthetic body');
        final event = await offline.readEventDetail(
          OfflineRecordKind.calendar,
          cloudEvent,
        );
        expect(event.name, 'Synthetic calendar event');
        expect(requests, hasLength(beforeOffline));
        await expectHandbookUntouched();
        access.lock();

        final uploaded = await service().uploadLocalToCloud(owner);
        expect(uploaded.succeeded, isTrue, reason: uploaded.failureReason);
        expect(uploaded.moved, 2);
        expect(await local(owner), isEmpty);
        expect(
          await store.list(owner: owner, resource: 'calendar_events'),
          isEmpty,
        );
        final cloudById = {for (final row in rows) row['record']['id']: row};
        expect(cloudById.keys, unorderedEquals([cloudEvent, cloudMemory]));
        expect(cloudById[cloudEvent]!['table_name'], 'calendar_events');
        expect(
          cloudById[cloudEvent]!['record']['name'],
          'Synthetic calendar event',
        );
        expect(cloudById[cloudMemory]!['table_name'], 'memory_trace');
        expect(
          cloudById[cloudMemory]!['record']['description'],
          'Synthetic body',
        );
        expect(restoredPayload, hasLength(2));
        await store.setPreferredLocation(owner, DataStorageLocation.cloud);
        await expectHandbookUntouched();
      },
    );
  }
  test(
    'uploads ledger accounts under canonical categories, without changing IDs or archives',
    () async {
      restoreEnabled = true;
      const owner = 'one@example.com';
      for (final (table, id, category, active) in [
        ('accounting_account', 'legacy', 'uncategorized', null),
        ('point_record_account', 'group', '團體', true),
        ('point_record_account', 'archived', '', false),
        ('accounting_account', 'master', 'master', true),
      ]) {
        await store.put(
          owner: owner,
          resource: table,
          id: id,
          data: {
            'id': id,
            'account': id,
            'category': category,
            'is_valid': active,
            'created_by': owner,
          },
        );
      }
      await store.put(
        owner: owner,
        resource: 'accounting_detail',
        id: 'detail',
        data: {'id': 'detail', 'account_id': 'legacy', 'value': 10},
      );
      final result = await service().uploadLocalToCloud(owner);
      expect(result.succeeded, true);
      expect(result.moved, 5);
      final mapped = {
        for (final item in restoredPayload!)
          item['record']['id']: item['record'],
      };
      expect(mapped['legacy']['category'], 'personal');
      expect(mapped['legacy']['is_valid'], true);
      expect(mapped['group']['category'], 'project');
      expect(mapped['archived']['is_valid'], false);
      expect(mapped['master']['category'], 'master');
      expect(mapped['detail']['account_id'], 'legacy');
    },
  );
  test(
    'missing retention RPCs never use the legacy restore or erase local data',
    () async {
      await store.put(
        owner: 'one@example.com',
        resource: 'memory_trace',
        id: 'kept',
        data: {'id': 'kept'},
      );
      await expectLater(
        service().cloudAnswerRetention(),
        throwsA(isA<PostgrestException>()),
      );
      expect(
        (await service().uploadLocalToCloud('one@example.com')).succeeded,
        isFalse,
      );
      expect((await local()).single['id'], 'kept');
      expect(requests.map((r) => r.url.pathSegments.last), [
        'get_my_cloud_answer_retention',
        'restore_local_personal_records_with_retention',
      ]);
    },
  );
  test(
    'only actual local answer history needs cloud retention preflight',
    () async {
      expect(await service().hasLocalAnswerHistory('one@example.com'), isFalse);
      await store.put(
        owner: 'one@example.com',
        resource: 'game_user',
        id: 'progress',
        data: {'id': 'progress'},
      );
      expect(await service().hasLocalAnswerHistory('one@example.com'), isFalse);
      await store.put(
        owner: 'one@example.com',
        resource: 'game_word_search_user',
        id: 'answer',
        data: {'id': 'answer'},
      );
      expect(await service().hasLocalAnswerHistory('one@example.com'), isTrue);
      expect(requests, isEmpty);
    },
  );
  int deleteCalls() => requests
      .where(
        (r) => r.url.path.endsWith(
          'delete_cloud_records_and_revoke_shares_after_local_copy',
        ),
      )
      .length;
  test(
    'cursor envelope follows short pages with no terminal empty probe',
    () async {
      cap = 2;
      final pages = await RepositoryCloudTransferExport(
        client: client,
      ).pages('one@example.com').toList();
      expect(pages.map((p) => p.length), [2, 1]);
      expect(requests, hasLength(2));
      expect(jsonDecode(requests.first.body)['p_after'], isNull);
      expect(jsonDecode(requests.last.body)['p_after'], {
        'table_name': 'memory_trace',
        'id': (rows[1]['record'] as Map)['id'].toString(),
      });
      expect(pages.first.first['record']['master_graph_url'], 'Zm9v');
      expect(requests.every((r) => !r.url.path.contains('excel')), isTrue);
    },
  );
  test(
    '1000+ records retain every image/subevent/game record before deletion',
    () async {
      rows = [
        for (var i = 0; i < 1001; i++) record(i),
        {
          'table_name': 'game_social_scenarios',
          'record': {
            'id': 'social',
            'choices': [
              {'text': 'choice'},
            ],
          },
        },
        {
          'table_name': 'game_user',
          'record': {'id': 'score', 'score': 23.4},
        },
      ];
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.succeeded, isTrue);
      expect(result.moved, 1003);
      expect(deletedPayload, hasLength(1003));
      expect(await local(), hasLength(1001));
      final first = (await local()).first;
      expect(first['master_graph_url'], 'Zm9v');
      expect(first['sub_events'], [
        {'name': 'child'},
      ]);
      expect(
        (await store.list(
          owner: 'one@example.com',
          resource: 'game_social_scenarios',
        )).single['choices'],
        [
          {'text': 'choice'},
        ],
      );
      expect(
        (await store.list(
          owner: 'one@example.com',
          resource: 'game_user',
        )).single['score'],
        23.4,
      );
      expect(deleteCalls(), 1);
      expect(
        requests.where(
          (r) => r.url.path.endsWith('/get_my_cloud_transfer_setup'),
        ),
        hasLength(1),
      );
      expect(
        requests.any(
          (r) =>
              r.url.path.endsWith('/game_list') ||
              r.url.path.endsWith('/dashboard_setting'),
        ),
        isFalse,
      );
    },
  );
  test(
    'missing transfer setup never reads old tables or deletes cloud data',
    () async {
      catalogVersion = null;
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.succeeded, isFalse);
      expect(deleteCalls(), 0);
      expect(await local(), isEmpty);
      expect(
        requests.any(
          (r) =>
              r.url.path.endsWith('/game_list') ||
              r.url.path.endsWith('/dashboard_setting'),
        ),
        isFalse,
      );
    },
  );
  test(
    'transfer sends cached revision and replaces the catalog only when it changes',
    () async {
      rows = [];
      catalogVersion = '1';
      final catalog = RepositoryVersionedGameCatalog(store);
      final sent = <Object?>[];
      for (final revision in ['1', '1', '2']) {
        catalogVersion = revision;
        requests.clear();
        expect(
          (await service().moveCloudToLocal('one@example.com')).succeeded,
          isTrue,
        );
        final setup = requests.singleWhere(
          (r) => r.url.path.endsWith('/get_my_cloud_transfer_setup'),
        );
        sent.add((jsonDecode(setup.body) as Map)['p_catalog_version']);
        expect(
          requests.any(
            (r) =>
                r.url.path.endsWith('/game_list') ||
                r.url.path.endsWith('/dashboard_setting'),
          ),
          isFalse,
        );
        final snapshot = (await catalog.read('one@example.com'))!;
        expect(snapshot.version, revision);
        expect(snapshot.rows.single['id'], 'game-$revision');
      }
      expect(sent, [null, '1', '1']);
    },
  );
  test(
    'later export failure rolls back staged copies and never deletes cloud data',
    () async {
      cap = 2;
      failSecond = true;
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.succeeded, isFalse);
      expect(await local(), isEmpty);
      expect(deleteCalls(), 0);
    },
  );
  test(
    'received calendar events never enter the move or delete list',
    () async {
      rows = [
        for (final (id, owner) in [
          (1, 'one@example.com'),
          (2, 'other@example.com'),
        ])
          {
            'table_name': 'calendar_events',
            'record': {'id': 'id$id', 'account': owner},
          },
      ];
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.moved, 1);
      expect(deletedPayload, [
        {'table_name': 'calendar_events', 'id': 'id1'},
      ]);
      expect(
        await store.contains(
          owner: 'one@example.com',
          resource: 'calendar_events',
          id: 'id2',
        ),
        isFalse,
      );
    },
  );
  test(
    'filtered local reads isolate owner, resource and matching rows',
    () async {
      for (final (owner, resource, id, game) in [
        ('one@example.com', 'game_user', '1', 'wanted'),
        ('one@example.com', 'game_user', '2', 'other'),
        ('two@example.com', 'game_user', '3', 'wanted'),
        ('one@example.com', 'other_resource', '4', 'wanted'),
      ]) {
        await store.put(
          owner: owner,
          resource: resource,
          id: id,
          data: {'id': id, 'game_id': game},
        );
      }
      final result = await store.readOnlyMatchingRows(
        owner: 'one@example.com',
        resource: 'game_user',
        matches: (row) => row['game_id'] == 'wanted',
      );
      expect(result.map((row) => row['id']), ['1']);
      expect(
        await store.readOnlyRows(
          owner: 'one@example.com',
          resource: 'game_user',
        ),
        hasLength(2),
      );
    },
  );
  test(
    'unsupported later resource cannot leave a partial local transfer',
    () async {
      cap = 2;
      rows = [record(1), record(2), record(3, table: 'unsupported')];
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.succeeded, isFalse);
      expect(await local(), isEmpty);
      expect(deleteCalls(), 0);
    },
  );
  test('bad later ID rolls back earlier pages', () async {
    cap = 2;
    rows = [
      record(1),
      record(2),
      {
        'table_name': 'memory_trace',
        'record': {'description': 'no id'},
      },
    ];
    final result = await service().moveCloudToLocal('one@example.com');
    expect(result.succeeded, isFalse);
    expect(await local(), isEmpty);
    expect(deleteCalls(), 0);
  });
  test(
    'preexisting local conflict is preserved while new staged records roll back',
    () async {
      cap = 2;
      await store.put(
        owner: 'one@example.com',
        resource: 'memory_trace',
        id: 'id3',
        data: {'id': 'id3', 'name': 'keep'},
      );
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.succeeded, isFalse);
      expect((await local()).single['name'], 'keep');
      expect(deleteCalls(), 0);
    },
  );
  for (final lost in [false, true]) {
    test(
      'uncertain cloud cleanup keeps all local copies (lost=$lost)',
      () async {
        deleteLost = lost;
        deleteMismatch = !lost;
        final result = await service().moveCloudToLocal('one@example.com');
        expect(result.succeeded, isFalse);
        expect(
          result.failureReason,
          'cloud_delete_unconfirmed_local_copy_kept',
        );
        expect(await local(), hasLength(3));
        expect(deleteCalls(), 1);
        expect(
          await store.list(
            owner: 'one@example.com',
            resource: 'dashboard_setting',
          ),
          hasLength(1),
        );
      },
    );
  }
  test(
    'account switch stops paging and does not touch the other local account',
    () async {
      cap = 2;
      switchSecond = true;
      await store.put(
        owner: 'two@example.com',
        resource: 'memory_trace',
        id: 'keep',
        data: {'id': 'keep'},
      );
      final result = await service().moveCloudToLocal('one@example.com');
      expect(result.succeeded, isFalse);
      expect(await local(), isEmpty);
      expect(await local('two@example.com'), hasLength(1));
      expect(deleteCalls(), 0);
    },
  );
  test('duplicate export row fails instead of repeated downloads', () async {
    cap = 1;
    rows = [record(1), record(1)];
    final result = await service().moveCloudToLocal('one@example.com');
    expect(result.succeeded, isFalse);
    expect(await local(), isEmpty);
    expect(deleteCalls(), 0);
  });
}
