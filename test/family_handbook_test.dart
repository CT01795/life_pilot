import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_family_handbook_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/family_handbook/controller_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_templates.dart';
import 'package:life_pilot/family_handbook/page_family_handbook.dart';
import 'package:life_pilot/family_handbook/repository_family_cloud.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/family_handbook/service_family_export.dart';
import 'package:life_pilot/family_handbook/widgets_family_date_dialog.dart';
import 'package:life_pilot/family_handbook/widgets_family_record_editor.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class _FaultyTransferStore implements FamilyVaultStore {
  _FaultyTransferStore(this.store);
  final FamilyVaultStore store;
  bool omitCopiedEntries = false;
  bool failCleanup = false;
  bool loseNextWriteResponse = false;
  bool repeatIndexRows = false;
  int snapshotReads = 0;
  int recordReads = 0;
  int headerReads = 0;
  int indexReads = 0;
  Completer<void>? headerGate;
  Completer<void>? indexCompleted;

  @override
  Future<FamilyJson?> header() async {
    headerReads++;
    await headerGate?.future;
    return store.header();
  }

  @override
  Future<List<FamilyJson>> index(FamilyGuard guard) async {
    indexReads++;
    final rows = await store.index(guard);
    indexCompleted?.complete();
    return repeatIndexRows ? [...rows, ...rows] : rows;
  }

  @override
  Future<FamilyJson?> record(String id) {
    recordReads++;
    return store.record(id);
  }

  @override
  Future<FamilyJson?> snapshot() async {
    snapshotReads++;
    final snapshot = await store.snapshot();
    return omitCopiedEntries && snapshot != null
        ? {...snapshot, 'entries': []}
        : snapshot;
  }

  @override
  Future<bool> replace(
    String? expected,
    FamilyJson snapshot,
    FamilyGuard guard,
  ) => store.replace(expected, snapshot, guard);
  @override
  Future<bool> removeVault({
    required String vault,
    required String version,
    required FamilyGuard guard,
  }) async {
    if (failCleanup) throw StateError('Disconnected before deletion');
    return store.removeVault(vault: vault, version: version, guard: guard);
  }

  @override
  Future<bool> mutate({
    required String vault,
    required String id,
    required String? expected,
    required FamilyJson? entry,
    required FamilyGuard guard,
  }) async {
    final saved = await store.mutate(
      vault: vault,
      id: id,
      expected: expected,
      entry: entry,
      guard: guard,
    );
    if (saved && loseNextWriteResponse) {
      loseNextWriteResponse = false;
      throw StateError('Disconnected after write');
    }
    return saved;
  }
}

final class _PendingCleanupStore
    implements FamilyVaultStore, FamilyVaultPreferences {
  _PendingCleanupStore({
    this.exists = true,
    this.cleanupPending = true,
    this.storage = FamilyStorage.device,
  });

  final bool exists;
  final bool cleanupPending;
  final FamilyStorage storage;
  bool failHeader = false;
  int headerReads = 0;

  @override
  Future<FamilyJson?> header() async {
    headerReads++;
    if (failHeader) throw StateError('test header read failed');
    return exists ? {'vault': 'example', 'version': 'new'} : null;
  }

  @override
  Future<FamilyStoragePreference> read() async => (
    storage: storage,
    receipt: null,
    pending: exists && cleanupPending
        ? (vault: 'example', sourceVersion: 'old', destinationVersion: 'new')
        : null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const password = 'independent document passphrase';

  test('a stalled cloud handbook header read times out', () async {
    final response = Completer<http.Response>();
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((_) => response.future),
    );
    addTearDown(() => client.dispose());
    final cloud = RepositoryFamilyCloud(
      client,
      'account',
      readTimeout: const Duration(milliseconds: 20),
    );
    await expectLater(cloud.header(), throwsA(isA<TimeoutException>()));
    response.complete(http.Response('[]', 200));
  });

  for (final (capped, grows) in [(false, false), (true, false), (true, true)]) {
    test(
      'cloud index avoids an empty probe (capped: $capped, grows: $grows)',
      () async {
        const owner = 'owner';
        final requests = <http.Request>[];
        final client = SupabaseClient(
          'https://example.supabase.co',
          'test-key',
          httpClient: MockClient((request) async {
            requests.add(request);
            final cursor = request.url.queryParameters['entry_id'];
            final ids = switch (cursor) {
              null => ['a'],
              'gt.a' when capped => ['b'],
              'gt.b' when grows => ['c'],
              _ => <String>[],
            };
            return http.Response(
              jsonEncode([
                for (final id in ids) {'id': id, 'index': 'encrypted'},
              ]),
              200,
              request: request,
              headers: {
                'content-type': 'application/json',
                'content-range': switch (cursor) {
                  null => capped ? '0-0/2' : '0-0/1',
                  'gt.a' when capped => grows ? '0-0/2' : '0-0/1',
                  'gt.b' when grows => '0-0/1',
                  _ => '*/*',
                },
              },
            );
          }),
        );
        addTearDown(() => client.dispose());
        await client.auth.setInitialSession(
          jsonEncode({
            'access_token': 'test-token',
            'token_type': 'bearer',
            'user': {
              'id': owner,
              'email': 'owner@example.com',
              'app_metadata': {},
              'user_metadata': {},
              'aud': 'authenticated',
              'created_at': '2026-01-01T00:00:00Z',
            },
          }),
        );
        final rows = await RepositoryFamilyCloud(client, owner).index(() {});
        expect(rows.map((row) => row['id']), [
          'a',
          if (capped) 'b',
          if (grows) 'c',
        ]);
        expect(
          requests,
          hasLength(
            grows
                ? 3
                : capped
                ? 2
                : 1,
          ),
        );
        expect(requests.first.url.queryParameters['limit'], '600');
        expect(requests.first.headers['prefer'], contains('count=exact'));
      },
    );
  }

  test('fast event-date parsing preserves canonical and legacy values', () {
    for (final value in [
      '2026-07-03',
      '2024-02-29',
      '2024-02-30',
      '0000-01-01',
      '20240703',
      '2024-07-03T03:45:00+08:00',
      '-0012-10-02',
      '2024-13-01',
    ]) {
      expect(parseFamilyRecordDay(value), DateTime.parse(value), reason: value);
    }
    expect(() => parseFamilyRecordDay('2026-xx-01'), throwsFormatException);
  });

  test('fast record timestamps preserve precision and legacy formats', () {
    for (final value in [
      '2026-07-03T01:02:03.456Z',
      '2026-07-03T01:02:03.456789Z',
      '0000-01-01T00:00:00.000Z',
      '2024-02-30T03:45:00.123Z',
      '2024-07-03T03:45:00.123+08:00',
      '-0012-10-02T01:02:03.456Z',
      '20240703',
    ]) {
      expect(
        parseFamilyRecordTimestamp(value),
        DateTime.parse(value),
        reason: value,
      );
    }
    expect(
      () => parseFamilyRecordTimestamp('2026-07-03T01:02:03.4x6Z'),
      throwsFormatException,
    );
  });

  test('device rebuilds an old summary index and keeps it in sync', () async {
    final db = await newDatabaseFactoryMemory().openDatabase('legacy-handbook');
    addTearDown(db.close);
    final header = stringMapStoreFactory.store('vaults').record('owner');
    await header.put(db, {'vault': 'vault', 'version': 'legacy'});
    final entries = stringMapStoreFactory.store('entries');
    await entries.record('owner/a').put(db, {
      'owner': 'owner',
      'id': 'a',
      'version': 'r1',
      'index': 'summary1',
      'body': 'large-body',
    });
    await entries.record('other/private').put(db, {
      'owner': 'other',
      'id': 'private',
      'version': 'other',
      'index': 'foreign',
      'body': 'private',
    });
    final device = RepositoryFamilyDevice(Future.value(db), 'owner');
    expect(await device.index(() {}), [
      {'id': 'a', 'version': 'r1', 'index': 'summary1'},
    ]);
    final summaries = stringMapStoreFactory.store('entry_summaries_v1');
    expect(
      (await summaries.record('owner/a').get(db))!.containsKey('body'),
      isFalse,
    );
    expect(await summaries.record('other/private').get(db), isNull);
    expect(
      await device.mutate(
        vault: 'vault',
        id: 'a',
        expected: 'r1',
        entry: {
          'id': 'a',
          'version': 'r2',
          'index': 'updated',
          'body': 'another-body',
        },
        guard: () {},
      ),
      isTrue,
    );
    expect((await device.index(() {})).single['index'], 'updated');
    expect(
      await device.mutate(
        vault: 'vault',
        id: 'a',
        expected: 'r2',
        entry: null,
        guard: () {},
      ),
      isTrue,
    );
    expect(await device.index(() {}), isEmpty);
  });

  test(
    'locking during a batched rebuild rolls back the encrypted projection',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'batched-handbook',
      );
      addTearDown(db.close);
      await stringMapStoreFactory.store('vaults').record('owner').put(db, {
        'vault': 'vault',
        'version': 'legacy',
      });
      final entries = stringMapStoreFactory.store('entries');
      final ids = [for (var i = 0; i < 130; i++) '$i'];
      await entries.records([for (final id in ids) 'owner/$id']).put(db, [
        for (final id in ids)
          {
            'owner': 'owner',
            'id': id,
            'version': 'r1',
            'index': 'encrypted',
            'body': 'not in projection',
          },
      ]);
      final device = RepositoryFamilyDevice(Future.value(db), 'owner');
      var checks = 0;
      await expectLater(
        device.index(() {
          if (++checks == 4) throw StateError('locked');
        }),
        throwsStateError,
      );
      final summaries = stringMapStoreFactory.store('entry_summaries_v1');
      expect(await summaries.find(db), isEmpty);
      final result = await device.index(() {});
      expect(result.map((row) => row['id']), unorderedEquals(ids));
      expect(result.every((row) => !row.containsKey('body')), isTrue);
    },
  );

  test(
    'storage status distinguishes cloud sign-in from a failed read',
    () async {
      final cloudOnly = _PendingCleanupStore(
        storage: FamilyStorage.cloud,
        cleanupPending: false,
      );
      final local = _PendingCleanupStore(cleanupPending: false)
        ..failHeader = true;
      ControllerFamilyHandbook create(
        FamilyVaultStore device,
        FamilyVaultPreferences preferences,
      ) => ControllerFamilyHandbook(
        repository: RepositoryFamilyVault('owner', device, preferences),
        authorized: () => true,
        exportFile: (_, _) async => null,
      );
      final offline = create(cloudOnly, cloudOnly);
      final device = create(local, local);
      addTearDown(offline.dispose);
      addTearDown(device.dispose);

      await offline.load();
      expect(
        offline.storageStatus,
        FamilyHandbookStorageStatus.cloudSignInRequired,
      );
      expect(cloudOnly.headerReads, 0);
      expect(offline.index, isNull);
      expect(
        offline.moveAvailability,
        FamilyHandbookMoveAvailability.signInRequired,
      );
      await device.load();
      expect(device.storageStatus, FamilyHandbookStorageStatus.readFailed);
      expect(device.index, isNull);
      local.failHeader = false;
      await device.load();
      expect(device.storageStatus, FamilyHandbookStorageStatus.available);
      expect(device.hasVault, isTrue);
    },
  );

  for (final source in FamilyStorage.values) {
    testWidgets('handbook has its own confirmed move action from $source', (
      tester,
    ) async {
      final store = _PendingCleanupStore(exists: false, storage: source);
      final access = ValueNotifier(true);
      final controller = ControllerFamilyHandbook(
        repository: RepositoryFamilyVault('owner', store, store, cloud: store),
        authorized: () => access.value,
        exportFile: (_, _) async => null,
      );
      addTearDown(access.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: PageFamilyHandbook(
            controller: controller,
            accessChanges: access,
            isAuthorized: () => access.value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final target = source == FamilyStorage.device ? '雲端' : '此裝置';
      expect(
        find.text(source == FamilyStorage.device ? '此裝置（加密）' : '雲端（加密）'),
        findsOneWidget,
      );
      expect(find.text('與行事曆、記帳等其他資料的儲存設定分開。'), findsOneWidget);
      final switchButton = find.widgetWithText(OutlinedButton, '手冊切換至$target');
      await tester.tap(switchButton);
      await tester.pumpAndSettle();
      expect(find.text('手冊切換至$target？'), findsOneWidget);
      expect(find.textContaining('不會搬移其他模組的資料'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(controller.location, source);
      expect(switchButton, findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final (localExists, cloudFails) in [
    (false, false),
    (true, false),
    (false, true),
  ]) {
    testWidgets(
      'cloud open prompt only appears after scoped discovery ($localExists, $cloudFails)',
      (tester) async {
        final device = _PendingCleanupStore(
          exists: localExists,
          cleanupPending: false,
        );
        final cloud = _PendingCleanupStore(cleanupPending: false)
          ..failHeader = cloudFails;
        final access = ValueNotifier(true);
        final controller = ControllerFamilyHandbook(
          repository: RepositoryFamilyVault(
            'owner',
            device,
            device,
            cloud: cloud,
          ),
          authorized: () => access.value,
          exportFile: (_, _) async => null,
        );
        addTearDown(access.dispose);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: PageFamilyHandbook(
              controller: controller,
              accessChanges: access,
              isAuthorized: () => access.value,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final open = find.widgetWithText(FilledButton, '開啟雲端手冊');
        expect(find.text('建立手冊'), findsNothing);
        expect(cloud.headerReads, localExists ? 0 : 1);
        if (localExists || cloudFails) {
          expect(open, findsNothing);
          final target = localExists ? '解鎖手冊' : '重新讀取';
          expect(
            find.widgetWithText(
              localExists ? FilledButton : OutlinedButton,
              target,
            ),
            findsOneWidget,
          );
        } else {
          expect(open, findsOneWidget);
          expect(find.text('已有雲端手冊'), findsOneWidget);
          expect(find.text('請用文件密碼開啟，不會搬移資料。'), findsOneWidget);
          expect(find.text('此裝置沒有手冊'), findsNothing);
          expect(find.text('手冊切換至雲端'), findsNothing);
          await tester.tap(open);
          await tester.pumpAndSettle();
          expect(find.text('請輸入雲端手冊的文件密碼'), findsOneWidget);
          expect(find.byType(EditableText), findsOneWidget);
          expect(
            tester.widget<EditableText>(find.byType(EditableText)).obscureText,
            isTrue,
          );
          await tester.tap(find.text('取消'));
          await tester.pumpAndSettle();
          expect(controller.index, isNull);
          expect(controller.location, FamilyStorage.device);
          expect(open, findsOneWidget);
        }
        controller.lock();
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  test(
    'remembering an opened cloud handbook cannot bypass local data or pending cleanup',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'adopt-cloud-guard',
      );
      addTearDown(db.close);
      final local = RepositoryFamilyDevice(Future.value(db), 'owner');
      void guard() {}
      const pending = (
        vault: 'moved',
        sourceVersion: 'old',
        destinationVersion: 'new',
      );
      await local.write(FamilyStorage.device, guard, pending: pending);
      expect(await local.selectCloudWhenDeviceEmpty(guard), isFalse);
      expect((await local.read()).pending, pending);
      await local.write(FamilyStorage.device, guard);
      final snapshot = {
        'header': {'vault': 'local', 'version': 'local-version'},
        'entries': <FamilyJson>[],
      };
      expect(await local.replace(null, snapshot, guard), isTrue);
      expect(await local.selectCloudWhenDeviceEmpty(guard), isFalse);
      expect((await local.read()).storage, FamilyStorage.device);
      expect(await local.snapshot(), snapshot);
    },
  );

  for (final online in [true, false]) {
    testWidgets(
      'handbook gates the main screen on one unlock (online: $online)',
      (tester) async {
        var mailDrafts = 0;
        final store = _PendingCleanupStore(
          cleanupPending: false,
          storage: online ? FamilyStorage.cloud : FamilyStorage.device,
        );
        final access = ValueNotifier(true);
        final controller = ControllerFamilyHandbook(
          repository: RepositoryFamilyVault(
            'owner',
            store,
            store,
            cloud: online ? store : null,
          ),
          authorized: () => access.value,
          exportFile: (_, _) async => null,
        );
        addTearDown(access.dispose);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: PageFamilyHandbook(
              controller: controller,
              accessChanges: access,
              isAuthorized: () => access.value,
              supportEmail: 'support@example.test',
              contactSupport: () async {
                mailDrafts++;
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('新增紀錄'), findsNothing);
        await tester.tap(find.text('解鎖手冊'));
        await tester.pumpAndSettle();
        expect(controller.index, isNull);
        expect(find.text('請輸入文件密碼'), findsOneWidget);
        await tester.tap(find.text('忘記文件密碼？'));
        await tester.pumpAndSettle();
        expect(find.textContaining('管理員也不能替你開啟'), findsOneWidget);
        expect(mailDrafts, 0);
        await tester.tap(find.text('開啟郵件草稿'));
        await tester.pumpAndSettle();
        expect(mailDrafts, 1);
        expect(controller.index, isNull);
        access.value = false;
        await tester.pumpAndSettle();
        expect(find.text('請輸入文件密碼'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  for (final online in [true, false]) {
    testWidgets('pending cleanup exposes the resume button (online: $online)', (
      tester,
    ) async {
      final store = _PendingCleanupStore();
      final access = ValueNotifier(true);
      final controller = ControllerFamilyHandbook(
        repository: RepositoryFamilyVault(
          'owner',
          store,
          store,
          cloud: online ? store : null,
        ),
        authorized: () => access.value,
        exportFile: (_, _) async => null,
      );
      addTearDown(access.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: PageFamilyHandbook(
            controller: controller,
            accessChanges: access,
            isAuthorized: () => access.value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Mina手冊'), findsOneWidget);
      expect(find.text(familyHandbookPurpose), findsNothing);
      expect(find.text(familyHandbookNotice), findsNothing);
      final action = find.widgetWithText(TextButton, '繼續清理舊資料');
      expect(action, findsOneWidget);
      if (online) {
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.text('刪除舊位置前請輸入文件密碼'), findsOneWidget);
        final passwordField = find.byType(EditableText);
        expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
        await tester.enterText(passwordField, 'test document password');
        await tester.tap(find.byTooltip('顯示文件密碼'));
        await tester.pumpAndSettle();
        expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);
        expect(
          tester.widget<EditableText>(passwordField).controller.text,
          'test document password',
        );
        await tester.tap(find.byTooltip('隱藏文件密碼'));
        await tester.pumpAndSettle();
        expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pumpAndSettle();
        expect(find.text('刪除舊位置前請輸入文件密碼'), findsOneWidget);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.text('刪除舊位置前請輸入文件密碼'), findsNothing);
      } else {
        expect(tester.widget<TextButton>(action).onPressed, isNull);
        expect(find.text('請重新連線並登入，再按「繼續清理舊資料」。'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }

  testWidgets(
    'setting a document password reveals the confirmation separately',
    (tester) async {
      final store = _PendingCleanupStore(exists: false);
      final access = ValueNotifier(true);
      final controller = ControllerFamilyHandbook(
        repository: RepositoryFamilyVault('owner', store, store),
        authorized: () => access.value,
        exportFile: (_, _) async => null,
      );
      addTearDown(access.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: PageFamilyHandbook(
            controller: controller,
            accessChanges: access,
            isAuthorized: () => access.value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('建立手冊'));
      await tester.pumpAndSettle();
      final fields = find.byType(EditableText);
      expect(tester.widget<EditableText>(fields.first).obscureText, isTrue);
      expect(tester.widget<EditableText>(fields.last).obscureText, isTrue);
      await tester.enterText(fields.last, '確認這是文件密碼');
      await tester.tap(find.byTooltip('顯示確認密碼'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(fields.first).obscureText, isTrue);
      final confirmation = tester.widget<EditableText>(fields.last);
      expect(confirmation.obscureText, isFalse);
      expect(confirmation.controller.text, '確認這是文件密碼');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'required civil date supports backdating and an uncertainty flag',
    (tester) async {
      DateTime? saved;
      int? minute;
      bool? uncertain;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WidgetsFamilyRecordEditor(
              template: familyTemplatesById['cover']!,
              enabled: true,
              onChange: () {},
              pickDate: (_) async => null,
              onSave: (date, clock, flag, _) {
                saved = date;
                minute = clock;
                uncertain = flag;
              },
            ),
          ),
        ),
      );
      final dateField = find.widgetWithText(TextFormField, '事件／紀錄日期（必填）');
      final save = find.text('儲存紀錄');
      await tester.enterText(dateField, '2026-02-30');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(saved, isNull);
      expect(
        find.text('請輸入有效的日期（yyyy/MM/dd、yyyy-MM-dd 或 yyyyMMdd）'),
        findsOneWidget,
      );
      await tester.ensureVisible(dateField);
      await tester.enterText(dateField, '20240229');
      final timeField = find.widgetWithText(TextFormField, '事件時間（可留白）');
      await tester.ensureVisible(timeField);
      await tester.enterText(timeField, '18:20');
      final checkbox = find.text('實際日期不確定（仍請填最接近的日期）');
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.ensureVisible(save);
      await tester.tap(save);
      expect(saved, DateTime(2024, 2, 29));
      expect(minute, 18 * 60 + 20);
      expect(uncertain, isTrue);
    },
  );

  test(
    'civil date accepts exactly the three formats and rejects impossible dates',
    () {
      for (final text in [
        '2024/02/29',
        '2024-02-29',
        '20240229',
        ' 20240229 ',
      ]) {
        expect(parseFamilyDateInput(text), DateTime(2024, 2, 29), reason: text);
      }
      for (final text in [
        '2025/02/29',
        '2024-04-31',
        '20241301',
        '2024/02-29',
        '2024/2/9',
        '2024-02-29T13:00',
      ]) {
        expect(parseFamilyDateInput(text), isNull, reason: text);
      }
    },
  );

  testWidgets(
    'household accepts the three birth date inputs and composing text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(900, 2500);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, String>? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WidgetsFamilyRecordEditor(
              template: familyTemplatesById['household']!,
              enabled: true,
              pickDate: (_) async => null,
              onChange: () {},
              onSave: (_, _, _, values) => saved = values,
            ),
          ),
        ),
      );
      final births = find.widgetWithText(TextFormField, '出生年月日');
      await tester.enterText(births.at(0), '1990/02/28');
      await tester.enterText(births.at(1), '1989-12-09');
      await tester.enterText(births.at(2), '20200229');
      final care = find.widgetWithText(TextFormField, '照顧情況、生活或支持需求').first;
      final editable = find.descendant(
        of: care,
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(editable).keyboardType,
        TextInputType.multiline,
      );
      expect(tester.widget<EditableText>(editable).enableSuggestions, isTrue);
      expect(
        tester.widget<EditableText>(editable).enableIMEPersonalizedLearning,
        isFalse,
      );
      await tester.tap(care);
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '照顧',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 0, end: 2),
        ),
      );
      await tester.pump();
      expect(
        tester.widget<EditableText>(editable).controller.value.composing,
        const TextRange(start: 0, end: 2),
      );
      await tester.enterText(care, '平日接送\n晚間照顧');
      final status = find.widgetWithText(TextFormField, '婚姻狀態');
      await tester.ensureVisible(status);
      final statusEditor = find.descendant(
        of: status,
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(statusEditor).keyboardType,
        TextInputType.text,
      );
      expect(
        tester.widget<EditableText>(statusEditor).enableSuggestions,
        isTrue,
      );
      await tester.enterText(status, '尚未辦理');
      final save = find.text('儲存紀錄');
      await tester.ensureVisible(save);
      await tester.tap(save);
      expect(saved, {
        'mother_birth': '1990-02-28',
        'father_birth': '1989-12-09',
        'older_birth': '2020-02-29',
        'mother_details': '平日接送\n晚間照顧',
        'marriage': '尚未辦理',
      });
    },
  );

  testWidgets('the shared date dialog accepts manually entered dates', (
    tester,
  ) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => selected = await showDialog<DateTime>(
                context: context,
                builder: (_) => WidgetsFamilyDateDialog(
                  initialDate: DateTime(2026, 12, 11),
                ),
              ),
              child: const Text('Open date'),
            ),
          ),
        ),
      ),
    );
    for (final input in ['2024/02/29', '2024-02-29', '20240229']) {
      selected = null;
      await tester.tap(find.text('Open date'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, '手動輸入日期'),
        input,
      );
      await tester.tap(find.text('套用日期'));
      await tester.pumpAndSettle();
      expect(selected, DateTime(2024, 2, 29));
    }
  });

  test('bulk index ordering matches the single-row comparator', () {
    final rows = List<FamilyRecordIndex>.generate(180, (i) {
      final day = DateTime(2026 + i % 2, 1 + i % 3, 1 + i % 13);
      return (
        id: 'row-${i.toString().padLeft(3, '0')}',
        templateId: 'weekly',
        recordDate: day,
        recordMinute: i % 3 == 0 ? null : (i % 4) * 60,
        dateUncertain: i.isEven,
        createdAt: day.add(Duration(minutes: i % 5)),
        updatedAt: day,
        version: 'test',
      );
    });
    final expected = [...rows]..sort(compareFamilyRecords);
    sortFamilyRecordIndex(rows);
    expect(rows, expected);
  });

  test('event time wins within the day; equal times sort by creation', () {
    final day = DateTime(2026, 12, 11);
    FamilyRecordIndex row(String id, int? minute, int created) => (
      id: id,
      templateId: 'weekly',
      recordDate: day,
      recordMinute: minute,
      dateUncertain: false,
      createdAt: day.add(Duration(minutes: created)),
      updatedAt: day,
      version: 'revision',
    );
    final rows = [
      row('unknown', null, 5),
      row('earlier-clock', 480, 4),
      row('most-recent-write', 540, 3),
      row('older-write', 540, 2),
    ]..sort(compareFamilyRecords);
    expect(rows.map((entry) => entry.id), [
      'most-recent-write',
      'older-write',
      'earlier-clock',
      'unknown',
    ]);
  });

  testWidgets(
    'long forms build visible rows and validate dates that scrolled away',
    (tester) async {
      var saved = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WidgetsFamilyRecordEditor(
              template: familyTemplatesById['weekly']!,
              enabled: true,
              pickDate: (_) async => null,
              onChange: () {},
              onSave: (_, _, _, _) => saved = true,
            ),
          ),
        ),
      );
      final list = find.byType(ListView);
      final weekStart = find.widgetWithText(TextFormField, '該週起始日期');
      final save = find.text('儲存紀錄');
      expect(find.text('星期日'), findsNothing);
      expect(save.hitTestable(), findsOneWidget);
      await tester.enterText(weekStart, '2026/02/30');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.fling(list, const Offset(0, -3000), 2500);
      await tester.pumpAndSettle();
      expect(weekStart, findsNothing);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(saved, isFalse);
      expect(find.text('該週起始日期：$familyDateInputError'), findsOneWidget);
    },
  );

  test('covers the handbook and retains stable field ids', () {
    expect(familyTemplates.map((row) => row.section).toSet(), {
      for (var i = 0; i <= 10; i++) i,
    });
    for (final template in familyTemplates) {
      final ids = [
        for (final group in template.groups)
          for (final field in group.fields) field.id,
      ];
      expect(ids, ids.toSet().toList());
    }
    expect(familyTemplatesById['weekly']!.groups, hasLength(8));
  });

  test(
    'copying an unlocked handbook creates an independent device vault',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'family-device-copy',
      );
      addTearDown(db.close);
      final original = RepositoryFamilyDevice(Future.value(db), 'original');
      final copy = RepositoryFamilyDevice(Future.value(db), 'copy');
      final sourceRepo = RepositoryFamilyVault('original', original, original);
      final copyRepo = RepositoryFamilyVault('copy', copy, copy);
      final controller = ControllerFamilyHandbook(
        repository: sourceRepo,
        copyDestination: copyRepo,
        authorized: () => true,
        exportFile: (_, _) async => null,
      );
      addTearDown(controller.dispose);
      addTearDown(copyRepo.clearSessionKey);
      await controller.load();
      await controller.create(password);
      final date = DateTime(2026, 11, 11);
      await controller.save(
        template: familyTemplatesById['grandparents']!,
        date: date,
        minute: 60,
        dateUncertain: true,
        input: {'timeline': 'private value'},
      );
      final snapshot = await original.snapshot();
      const nextPassword = 'another document passphrase';
      controller.lock();
      await expectLater(
        controller.copyAsNew(nextPassword),
        throwsA(isA<FamilyVaultException>()),
      );
      expect(await copy.header(), isNull);
      await controller.unlockIndex(password);
      await controller.copyAsNew(nextPassword);
      expect(controller.hasDeviceCopy, isTrue);
      expect(await original.snapshot(), snapshot);
      expect(
        jsonEncode(await copy.snapshot()),
        isNot(contains('private value')),
      );
      final wrongPassword = isA<FamilyVaultException>().having(
        (e) => e.reason,
        'reason',
        FamilyVaultError.password,
      );
      await expectLater(
        copyRepo.list(FamilyStorage.device, password, () {}),
        throwsA(wrongPassword),
      );
      final entries = await copyRepo.list(
        FamilyStorage.device,
        nextPassword,
        () {},
      );
      expect(entries.single.recordDate, date);
      expect(entries.single.recordMinute, 60);
      expect(entries.single.dateUncertain, isTrue);
      expect(
        (await copyRepo.read(
          FamilyStorage.device,
          entries.single,
          () {},
        )).values['timeline'],
        'private value',
      );
      final copied = await copy.snapshot();
      await expectLater(
        controller.copyAsNew(password),
        throwsA(
          isA<FamilyVaultException>().having(
            (e) => e.reason,
            'reason',
            FamilyVaultError.conflict,
          ),
        ),
      );
      expect(await copy.snapshot(), copied);
      expect(await original.snapshot(), snapshot);
    },
  );

  test(
    'large unlock sorts summaries without reading any record bodies',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'family-large-index',
      );
      addTearDown(db.close);
      final device = RepositoryFamilyDevice(Future.value(db), 'device');
      final tracked = _FaultyTransferStore(device);
      final repository = RepositoryFamilyVault('owner', tracked, device);
      final controller = ControllerFamilyHandbook(
        repository: repository,
        authorized: () => true,
        exportFile: (_, _) async => null,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.create(password);
      for (var minute = 0; minute < 70; minute++) {
        await controller.save(
          template: familyTemplatesById['grandparents']!,
          date: DateTime(2026, 10),
          minute: minute,
          dateUncertain: false,
          input: {'timeline': 'entry $minute'},
        );
      }
      final expected = controller.index!.toList();
      controller.lock();
      expect(controller.index, isNull);
      await controller.unlockIndex(password);
      expect(controller.index, orderedEquals(expected));
      expect(tracked.recordReads, 0);
    },
  );

  for (final storage in FamilyStorage.values) {
    test(
      'handbook opens with one early encrypted index read ($storage)',
      () async {
        final db = await newDatabaseFactoryMemory().openDatabase('family-warm');
        addTearDown(db.close);
        final preferences = RepositoryFamilyDevice(Future.value(db), 'owner');
        final tracked = _FaultyTransferStore(
          RepositoryFamilyDevice(Future.value(db), storage.name),
        );
        await preferences.write(storage, () {});
        final repository = RepositoryFamilyVault(
          'owner',
          storage == FamilyStorage.device ? tracked : preferences,
          preferences,
          cloud: storage == FamilyStorage.cloud ? tracked : null,
        );
        final controller = ControllerFamilyHandbook(
          repository: repository,
          authorized: () => true,
          exportFile: (_, _) async => null,
        );
        addTearDown(controller.dispose);
        await controller.load();
        await controller.create(password);
        for (var i = 0; i < 3; i++) {
          await controller.save(
            template: familyTemplatesById['grandparents']!,
            date: DateTime(2026, 10),
            minute: i,
            dateUncertain: false,
            input: {'timeline': 'entry $i'},
          );
        }
        controller.lock();
        final headers = tracked.headerReads;
        final indexes = tracked.indexReads;
        final derived = repository.keyDerivations;
        final warmed = tracked.indexCompleted = Completer<void>();
        await controller.load();
        await warmed.future;
        tracked.indexCompleted = null;
        expect(controller.index, isNull);
        expect(repository.keyDerivations, derived);
        expect(tracked.headerReads, headers + 1);
        expect(tracked.indexReads, indexes + 1);
        final dismiss = controller.prepareUnlockIndex();
        await controller.unlockIndex(password);
        dismiss();
        expect(tracked.headerReads, headers + 2);
        expect(tracked.indexReads, indexes + 1);
        expect(tracked.recordReads, 0);
        expect(repository.keyDerivations, derived + 1);
        expect(controller.index!.map((row) => row.recordMinute), [2, 1, 0]);
      },
    );
  }

  test(
    'unlock reuses only same-version encrypted summaries read during password entry',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'family-prefetch',
      );
      addTearDown(db.close);
      final device = RepositoryFamilyDevice(Future.value(db), 'device');
      final tracked = _FaultyTransferStore(device);
      final repository = RepositoryFamilyVault('owner', tracked, device);
      final controller = ControllerFamilyHandbook(
        repository: repository,
        authorized: () => true,
        exportFile: (_, _) async => null,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.create(password);
      Future<void> add(String text) => controller.save(
        template: familyTemplatesById['grandparents']!,
        date: DateTime(2026, 10),
        dateUncertain: false,
        input: {'timeline': text},
      );
      await add('previous');
      controller.lock();
      Future<VoidCallback> prepare() async {
        final finished = tracked.indexCompleted = Completer<void>();
        final cancel = controller.prepareUnlockIndex();
        await finished.future;
        tracked.indexCompleted = null;
        return cancel;
      }

      final cancel = await prepare();
      final beforeUnlock = tracked.indexReads;
      expect(repository.keyDerivations, 1);
      expect(controller.index, isNull);
      await controller.unlockIndex(password);
      cancel();
      expect(tracked.indexReads, beforeUnlock);
      expect(tracked.recordReads, 0);
      expect(controller.index, hasLength(1));
      await add('second');
      final changed = (await device.snapshot())!;
      final originalHeader = Map<String, dynamic>.from(
        changed['header'] as Map,
      );
      controller.lock();
      final cancelStale = await prepare();
      // Simulate another writer deleting a row after the warm read.
      expect(
        await device.replace(originalHeader['version'] as String, {
          'header': {...originalHeader, 'version': 'replaced'},
          'entries': [(changed['entries'] as List).first],
        }, () {}),
        isTrue,
      );
      final beforeRetry = tracked.indexReads;
      await controller.unlockIndex(password);
      cancelStale();
      expect(tracked.indexReads, beforeRetry + 1);
      expect(controller.index, hasLength(1));
    },
  );

  test(
    'multiple entries, uncertain dates, encrypted ownership and verified storage switches',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase('family-tests');
      addTearDown(db.close);
      final otherDataDb = await newDatabaseFactoryMemory().openDatabase(
        'ordinary-data',
      );
      addTearDown(otherDataDb.close);
      final otherData = LocalDataStore.withDatabase(otherDataDb);
      const ordinaryOwner = 'person@example.test';
      const ordinaryResource = 'calendar_events';
      await otherData.setPreferredLocation(
        ordinaryOwner,
        DataStorageLocation.cloud,
      );
      await otherData.put(
        owner: ordinaryOwner,
        resource: ordinaryResource,
        id: 'regular-event',
        data: {'id': 'regular-event', 'name': 'Ordinary event'},
      );
      Future<void> expectOrdinaryData(
        DataStorageLocation expectedLocation,
      ) async {
        expect(
          await otherData.preferredLocation(ordinaryOwner),
          expectedLocation,
        );
        final row = await otherData.readOnlyRow(
          owner: ordinaryOwner,
          resource: ordinaryResource,
          id: 'regular-event',
        );
        expect(row?['name'], 'Ordinary event');
      }

      final device = RepositoryFamilyDevice(Future.value(db), 'first-device');
      final trackedDevice = _FaultyTransferStore(device);
      final cloud = RepositoryFamilyDevice(Future.value(db), 'first-cloud');
      final transfer = _FaultyTransferStore(cloud);
      final other = RepositoryFamilyDevice(Future.value(db), 'second-device');
      final repo = RepositoryFamilyVault(
        'first-account',
        trackedDevice,
        device,
        cloud: transfer,
      );
      var clock = DateTime(2026, 12, 11, 13);
      var allowed = true;
      String? exported;
      final controller = ControllerFamilyHandbook(
        repository: repo,
        authorized: () => allowed,
        exportFile: (name, data) async {
          exported = utf8.decode(data);
          return name;
        },
        now: () => clock,
      );
      addTearDown(controller.dispose);
      await controller.load();
      await controller.create(password);
      expect(controller.location, FamilyStorage.device);
      expect(controller.moveAvailability, FamilyHandbookMoveAvailability.ready);
      await expectOrdinaryData(DataStorageLocation.cloud);
      expect(repo.keyDerivations, 1);
      final template = familyTemplatesById['grandparents']!;
      final day = DateTime(2026, 11, 1);
      Future<void> saveFirstDraft() => controller.save(
        draftId: 'c4134dc8-4f9d-4d98-b529-57537af0aed1',
        template: template,
        date: day,
        minute: 780,
        dateUncertain: true,
        input: {'timeline': '<script>private1</script>'},
      );
      trackedDevice.loseNextWriteResponse = true;
      await expectLater(saveFirstDraft(), throwsStateError);
      expect(controller.index, isEmpty);
      clock = clock.add(const Duration(seconds: 10));
      await saveFirstDraft();
      final first = controller.index!.single;
      clock = clock.add(const Duration(minutes: 1));
      await saveFirstDraft();
      expect(controller.index!.single.version, first.version);
      expect(controller.index!.single.createdAt, first.createdAt);
      await controller.save(
        template: template,
        date: day,
        minute: 780,
        dateUncertain: false,
        input: {'timeline': 'private2'},
      );
      expect(controller.index!.map((row) => row.id).toSet(), hasLength(2));
      expect(controller.index!.last.id, first.id);
      expect(controller.index!.last.dateUncertain, isTrue);
      trackedDevice.repeatIndexRows = true;
      await controller.refreshIndex();
      expect(controller.index, hasLength(2));
      trackedDevice.repeatIndexRows = false;
      expect(
        repo.keyDerivations,
        1,
        reason: 'same-session saves reuse the key',
      );
      expect(jsonEncode(await device.snapshot()), isNot(contains('private')));
      void stillAuthorized() => expect(allowed, isTrue);
      expect(
        jsonEncode(await device.index(stillAuthorized)),
        isNot(contains('recordDate')),
      );
      expect(await other.header(), isNull);
      await expectLater(
        controller.unlockIndex('wrong password'),
        throwsA(isA<FamilyVaultException>()),
      );
      expect(
        repo.keyDerivations,
        2,
        reason: 'a wrong password must not use the cached key',
      );
      final beforeRead = trackedDevice.headerReads;
      expect(
        (await controller.read(first)).values['timeline'],
        '<script>private1</script>',
      );
      expect(trackedDevice.headerReads, beforeRead);
      expect(
        repo.keyDerivations,
        2,
        reason: 'reading during an unlocked session does not rederive the key',
      );
      controller.lock();
      await expectLater(
        controller.read(first),
        throwsA(
          isA<FamilyVaultException>().having(
            (e) => e.reason,
            'reason',
            FamilyVaultError.locked,
          ),
        ),
      );
      final beforeIndex = trackedDevice.indexReads;
      final headerGate = trackedDevice.headerGate = Completer<void>();
      final unlocking = controller.unlockIndex(password);
      await Future<void>.delayed(Duration.zero);
      expect(trackedDevice.indexReads, beforeIndex + 1);
      expect(controller.index, isNull);
      headerGate.complete();
      trackedDevice.headerGate = null;
      await unlocking;
      expect(
        repo.keyDerivations,
        3,
        reason: 'locking must discard the cached key',
      );

      clock = clock.add(const Duration(minutes: 1));
      await controller.save(
        template: template,
        date: DateTime(2026, 12, 1),
        minute: 710,
        dateUncertain: true,
        input: {'timeline': '<script>private revised</script>'},
        previous: first,
      );
      final edited = controller.index!.first;
      expect(edited.id, first.id);
      expect(edited.createdAt, first.createdAt);
      expect(edited.updatedAt.isAfter(first.updatedAt), isTrue);
      final snapshotsBeforeExport = trackedDevice.snapshotReads;
      final recordsBeforeExport = trackedDevice.recordReads;
      final headersBeforeExport = trackedDevice.headerReads;
      await controller.export(format: FamilyExportFormat.html, id: edited.id);
      expect(trackedDevice.snapshotReads, snapshotsBeforeExport);
      expect(trackedDevice.recordReads, recordsBeforeExport + 1);
      expect(trackedDevice.headerReads, headersBeforeExport);
      expect(
        exported,
        contains('&lt;script&gt;private revised&lt;/script&gt;'),
      );
      expect(exported, isNot(contains('private2')));
      expect(exported, contains('實際日期不確定'));
      expect(exported, contains('2026-12-01 11:50'));
      await expectLater(
        controller.export(
          format: FamilyExportFormat.html,
          id: edited.id,
          date: DateTime(2026, 12, 2),
        ),
        throwsA(
          isA<FamilyVaultException>().having(
            (error) => error.reason,
            'reason',
            FamilyVaultError.empty,
          ),
        ),
      );

      transfer.omitCopiedEntries = true;
      await expectLater(
        controller.switchStorage(FamilyStorage.cloud, password),
        throwsA(isA<FamilyVaultException>()),
      );
      expect(await device.index(stillAuthorized), hasLength(2));
      expect((await device.read()).storage, FamilyStorage.device);
      transfer.omitCopiedEntries = false;
      await otherData.setPreferredLocation(
        ordinaryOwner,
        DataStorageLocation.local,
      );
      expect((await device.read()).storage, FamilyStorage.device);
      await controller.switchStorage(FamilyStorage.cloud, password);
      await expectOrdinaryData(DataStorageLocation.local);
      expect(controller.location, FamilyStorage.cloud);
      expect(await device.snapshot(), isNull);
      expect(await device.index(stillAuthorized), isEmpty);
      expect(await cloud.index(stillAuthorized), hasLength(2));
      expect(controller.index, hasLength(2));
      await controller.refreshIndex();
      await controller.delete(controller.index!.last);
      expect(await cloud.index(stillAuthorized), hasLength(1));
      final newDevice = RepositoryFamilyDevice(
        Future.value(db),
        'other-device',
      );
      final newRepo = RepositoryFamilyVault(
        'first-account',
        newDevice,
        newDevice,
        cloud: transfer,
      );
      final fresh = ControllerFamilyHandbook(
        repository: newRepo,
        authorized: () => allowed,
        exportFile: (_, _) async => null,
      );
      addTearDown(fresh.dispose);
      await fresh.load();
      expect(fresh.hasExistingCloudHandbook, isTrue);
      expect(fresh.index, isNull);
      expect((await newDevice.read()).storage, FamilyStorage.device);
      final cloudBeforeOpening = await cloud.snapshot();
      await expectLater(
        fresh.openExistingCloud('wrong document password'),
        throwsA(
          isA<FamilyVaultException>().having(
            (e) => e.reason,
            'reason',
            FamilyVaultError.password,
          ),
        ),
      );
      expect(fresh.index, isNull);
      expect((await newDevice.read()).storage, FamilyStorage.device);
      await fresh.openExistingCloud(password);
      expect(fresh.index!.single.id, controller.index!.single.id);
      expect(fresh.location, FamilyStorage.cloud);
      expect(fresh.moveTarget, FamilyStorage.device);
      expect(fresh.moveAvailability, FamilyHandbookMoveAvailability.ready);
      expect(await newDevice.snapshot(), isNull);
      expect(await cloud.snapshot(), cloudBeforeOpening);
      expect((await newDevice.read()).pending, isNull);
      final recordBeforeMove = await fresh.read(fresh.index!.single);

      transfer.failCleanup = true;
      await otherData.setPreferredLocation(
        ordinaryOwner,
        DataStorageLocation.cloud,
      );
      expect((await device.read()).storage, FamilyStorage.cloud);
      await fresh.switchStorage(FamilyStorage.device);
      await expectOrdinaryData(DataStorageLocation.cloud);
      expect(await newDevice.index(stillAuthorized), hasLength(1));
      expect((await newDevice.read()).storage, FamilyStorage.device);
      expect((await newDevice.read()).pending, isNotNull);
      expect(await cloud.index(stillAuthorized), hasLength(1));
      await fresh.load();
      expect(fresh.cleanupPending, isTrue);
      expect(
        fresh.moveAvailability,
        FamilyHandbookMoveAvailability.cleanupPending,
      );
      expect(fresh.canRetryCleanup, isTrue);
      transfer.failCleanup = false;
      await fresh.retryCleanup();
      expect(fresh.cleanupPending, isFalse);
      expect(await cloud.snapshot(), isNull);
      expect(await cloud.index(stillAuthorized), isEmpty);
      expect(await newDevice.index(stillAuthorized), hasLength(1));
      final recordOnNewDevice = await fresh.read(fresh.index!.single);
      expect(recordOnNewDevice.toJson(), recordBeforeMove.toJson());
      await expectOrdinaryData(DataStorageLocation.cloud);
      expect(await device.index(stillAuthorized), isEmpty);
      allowed = false;
      await expectLater(
        controller.unlockIndex(password),
        throwsA(isA<FamilyVaultException>()),
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test(
    'handbook-only verified PIN supports cloud preference without unlocking other modules',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase('family-pin');
      addTearDown(db.close);
      final store = LocalDataStore.withDatabase(db);
      const owner = FamilyHandbookAccess.account;
      await store.setPreferredLocation(owner, DataStorageLocation.cloud);
      final profiles = RepositoryOfflineProfiles(store);
      final access = ControllerOfflineAccess(profiles);
      addTearDown(access.dispose);
      await profiles.enroll(
        account: owner,
        userId: 'admin-user',
        pin: '12345678',
        planEnd: null,
        modules: {
          OfflineProfile.familyHandbook: null,
          OfflineProfile.familyHandbookOnly: null,
        },
        isCurrent: () => true,
      );
      expect((await profiles.available()).single.isFamilyHandbookOnly, isTrue);
      expect(await access.unlock(owner, '12345678'), isTrue);
      expect(access.active!.allowsResource('calendar_events'), isFalse);
      await access.confirmActive(access.active!);
      access.lock();
      await profiles.renew(
        owner,
        'admin-user',
        eligible: false,
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await profiles.available(), isEmpty);
    },
  );

  test(
    'legacy handbook grants do not let another admin unlock the handbook',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase(
        'legacy-family-pin',
      );
      addTearDown(db.close);
      final store = LocalDataStore.withDatabase(db);
      final profiles = RepositoryOfflineProfiles(store);
      const other = 'other-admin@example.test';
      Future<void> enroll(Map<String, DateTime?> modules) => profiles.enroll(
        account: other,
        userId: 'other-admin',
        pin: '12345678',
        planEnd: null,
        modules: modules,
        isCurrent: () => true,
      );

      await store.setPreferredLocation(other, DataStorageLocation.local);
      await enroll({
        OfflineProfile.familyHandbook: null,
        OfflineProfile.familyHandbookOnly: null,
      });
      expect(await profiles.available(), isEmpty);
      expect(await profiles.unlock(other, '12345678'), isNull);

      await enroll({OfflineProfile.familyHandbook: null, 'game': null});
      final profile = await profiles.unlock(other, '12345678');
      expect(profile, isNotNull);
      expect(profile!.allowsModule(OfflineProfile.familyHandbook), isFalse);
      expect(profile.allowsModule('game'), isTrue);
      expect(profile.allowsResource('calendar_events'), isTrue);
    },
  );
}
