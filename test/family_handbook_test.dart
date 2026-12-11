import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/family_handbook/controller_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_templates.dart';
import 'package:life_pilot/family_handbook/page_family_handbook.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/family_handbook/service_family_export.dart';
import 'package:life_pilot/family_handbook/widgets_family_date_dialog.dart';
import 'package:life_pilot/family_handbook/widgets_family_record_editor.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:sembast/sembast_memory.dart';

final class _FaultyTransferStore implements FamilyVaultStore {
  _FaultyTransferStore(this.store);
  final FamilyVaultStore store;
  bool omitCopiedEntries = false;
  bool failCleanup = false;
  int snapshotReads = 0;
  int recordReads = 0;

  @override
  Future<FamilyJson?> header() => store.header();
  @override
  Future<List<FamilyJson>> index(FamilyGuard guard) => store.index(guard);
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
  }) => store.mutate(
    vault: vault,
    id: id,
    expected: expected,
    entry: entry,
    guard: guard,
  );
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

  @override
  Future<FamilyJson?> header() async =>
      exists ? {'vault': 'example', 'version': 'new'} : null;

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

  for (final online in [true, false]) {
    testWidgets('new record can open without an index read (online: $online)', (
      tester,
    ) async {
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
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('解鎖紀錄清單'), findsOneWidget);
      await tester.tap(find.text('新增紀錄'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('家庭成員與目前狀況'));
      await tester.pumpAndSettle();
      expect(find.byType(WidgetsFamilyRecordEditor), findsOneWidget);
      expect(controller.index, isNull);
      await tester.enterText(
        find.widgetWithText(TextFormField, '事件／紀錄日期（必填）'),
        '20261211',
      );
      await tester.tap(find.text('儲存紀錄'));
      await tester.pumpAndSettle();
      expect(find.text('儲存前請輸入文件密碼'), findsOneWidget);
      access.value = false;
      await tester.pumpAndSettle();
      expect(find.text('儲存前請輸入文件密碼'), findsNothing);
      expect(find.byType(WidgetsFamilyRecordEditor), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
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
    'multiple entries, uncertain dates, encrypted ownership and verified storage switches',
    () async {
      final db = await newDatabaseFactoryMemory().openDatabase('family-tests');
      addTearDown(db.close);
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
      expect(repo.keyDerivations, 1);
      final template = familyTemplatesById['grandparents']!;
      final day = DateTime(2026, 11, 1);
      await controller.save(
        password: password,
        template: template,
        date: day,
        minute: 780,
        dateUncertain: true,
        input: {'timeline': '<script>private1</script>'},
      );
      final first = controller.index!.single;
      clock = clock.add(const Duration(minutes: 1));
      await controller.save(
        password: password,
        template: template,
        date: day,
        minute: 780,
        dateUncertain: false,
        input: {'timeline': 'private2'},
      );
      expect(controller.index!.map((row) => row.id).toSet(), hasLength(2));
      expect(controller.index!.last.id, first.id);
      expect(controller.index!.last.dateUncertain, isTrue);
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
        controller.read(first, 'wrong password'),
        throwsA(isA<FamilyVaultException>()),
      );
      expect(
        repo.keyDerivations,
        2,
        reason: 'a wrong password must not use the cached key',
      );
      expect(
        (await controller.read(first, password)).values['timeline'],
        '<script>private1</script>',
      );
      expect(
        repo.keyDerivations,
        2,
        reason: 'correct re-entry does not rederive the key',
      );
      controller.lock();
      await controller.unlockIndex(password);
      expect(
        repo.keyDerivations,
        3,
        reason: 'locking must discard the cached key',
      );

      clock = clock.add(const Duration(minutes: 1));
      await controller.save(
        password: password,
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
      await controller.export(
        password: password,
        format: FamilyExportFormat.html,
        id: edited.id,
      );
      expect(trackedDevice.snapshotReads, snapshotsBeforeExport);
      expect(trackedDevice.recordReads, recordsBeforeExport + 1);
      expect(
        exported,
        contains('&lt;script&gt;private revised&lt;/script&gt;'),
      );
      expect(exported, isNot(contains('private2')));
      expect(exported, contains('實際日期不確定'));
      expect(exported, contains('2026-12-01 11:50'));

      transfer.omitCopiedEntries = true;
      await expectLater(
        controller.switchStorage(FamilyStorage.cloud, password),
        throwsA(isA<FamilyVaultException>()),
      );
      expect(await device.index(stillAuthorized), hasLength(2));
      expect((await device.read()).storage, FamilyStorage.device);
      transfer.omitCopiedEntries = false;
      await controller.switchStorage(FamilyStorage.cloud, password);
      expect(await device.snapshot(), isNull);
      expect(await device.index(stillAuthorized), isEmpty);
      expect(await cloud.index(stillAuthorized), hasLength(2));
      expect(controller.index, isNull);
      await controller.unlockIndex(password);
      await controller.delete(controller.index!.last, password);
      expect(await cloud.index(stillAuthorized), hasLength(1));
      transfer.failCleanup = true;
      await controller.switchStorage(FamilyStorage.device, password);
      expect(await device.index(stillAuthorized), hasLength(1));
      expect((await device.read()).storage, FamilyStorage.device);
      expect((await device.read()).pending, isNotNull);
      expect(await cloud.index(stillAuthorized), hasLength(1));
      await controller.load();
      expect(controller.cleanupPending, isTrue);
      transfer.failCleanup = false;
      await controller.retryCleanup(password);
      expect(controller.cleanupPending, isFalse);
      expect(await cloud.snapshot(), isNull);
      expect(await cloud.index(stillAuthorized), isEmpty);
      expect(await device.index(stillAuthorized), hasLength(1));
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
      const owner = 'admin@example.test';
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
}
