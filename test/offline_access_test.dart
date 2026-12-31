import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as image;
import 'package:life_pilot/accounting/model_account_thumbnail.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/offline_network_boundary.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/calendar/service_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/controller_puzzle_challenge.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/game/translation/page_game_translation.dart';
import 'package:life_pilot/game/widgets_puzzle_completion.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/controller_offline_export.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/repository_local_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';
import 'package:life_pilot/local_storage/controller_offline_memory.dart';
import 'package:life_pilot/local_storage/controller_offline_home.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/model_offline_ledger_entry.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/local_storage/page_offline_workspace.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_card.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/pages/home/widgets/page_selector_dropdown.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:life_pilot/record_statistics/controller_record_statistics.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/page_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/subscription/controller_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/utils/service/session_aware_http_client.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_detail_app_bar.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:provider/provider.dart';

Future<List<Map<String, dynamic>>> _readWorkspaceRows(
  ControllerOfflineRecords records,
  OfflineRecordKind kind, {
  String? parentId,
  AccountCategory? accountCategory,
  String ledgerSearch = '',
  bool? positiveEntry,
}) async {
  final page = await records.readWorkspaceLedgerPage(
    kind,
    offset: 0,
    parentId: parentId,
    accountCategory: accountCategory,
    filter: LedgerExplorerFilter(
      keyword: ledgerSearch,
      positive: positiveEntry,
    ),
  );
  return [for (final row in page.rows) row.source];
}

class _MemoryWorkbookExporter implements ServiceExportPlatform {
  Uint8List? bytes;

  @override
  Future<String> exportFile(String filename, Uint8List bytes) async {
    this.bytes = bytes;
    return filename;
  }
}

class _HomeSummaryFailureStore extends LocalDataStore {
  _HomeSummaryFailureStore(super.database) : super.withDatabase();

  bool failNewWallet = true;
  int newWalletSummaryReads = 0;

  @override
  Future<({num total, List<Map<String, dynamic>> rows})> ledgerDaySummary({
    required String owner,
    required String resource,
    required String accountId,
    required DateTime day,
    String? currency,
    int previewLimit = 5,
  }) {
    if (accountId == 'new-wallet' && previewLimit == 0) {
      newWalletSummaryReads++;
      if (failNewWallet) {
        return Future.error(StateError('New summary unavailable'));
      }
    }
    return super.ledgerDaySummary(
      owner: owner,
      resource: resource,
      accountId: accountId,
      day: day,
      currency: currency,
      previewLimit: previewLimit,
    );
  }
}

void main() {
  ModelOfflineMemorySearch emptyMemorySearch() => ModelOfflineMemorySearch(
    keywords: '',
    labels: (free: 'Free', pay: 'Paid', indoor: 'Indoor', outdoor: 'Outdoor'),
  );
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
    Map<String, DateTime?> modules = const {'pointsRecord': null, 'game': null},
  }) => profiles.enroll(
    account: account,
    userId: userId ?? 'id:$account',
    pin: pin,
    planEnd: end,
    modules: modules,
    isCurrent: () => true,
  );

  test(
    'PIN ledger prefill reuses a scoped read until write, switch or lock',
    () async {
      final tracked = _LedgerDraftReadStore(db);
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: tracked,
      );
      addTearDown(records.dispose);
      for (final kind in [
        OfflineRecordKind.accounting,
        OfflineRecordKind.points,
      ]) {
        final one = '${kind.name}-one';
        final two = '${kind.name}-two';
        for (final id in [one, two]) {
          await tracked.put(
            owner: a,
            resource: kind.resource,
            id: id,
            data: {'id': id, 'account': id},
          );
        }
        final entry = kind.child!;
        Future<Map<String, dynamic>?> draft(String id) =>
            records.ledgerEntryDraft(entry, accountId: id);
        Future<void> save(String id, int value) => records.save(entry, {
          'description': 'private name',
          'value': value,
          'date': '2026-12-01T00:00:00Z',
          if (kind == OfflineRecordKind.accounting) 'currency': 'TWD',
        }, parentId: id);
        final before = tracked.reads;
        expect(await draft(one), isNull);
        expect(await draft(one), isNull);
        expect(tracked.reads, before + 1);
        await save(one, 11);
        expect((await draft(one))?['value'], 11);
        expect(await draft(one), isNot(contains('description')));
        expect(tracked.reads, before + 2);
        expect(await draft(two), isNull);
        expect((await draft(one))?['value'], 11);
        expect(tracked.reads, before + 4);
      }
      access.lock();
      final before = tracked.reads;
      await expectLater(
        records.ledgerEntryDraft(
          OfflineRecordKind.pointsEntry,
          accountId: 'points-one',
        ),
        throwsStateError,
      );
      expect(tracked.reads, before);
    },
  );

  test(
    'PIN cleanup is owner-scoped, checks modules and rechecks the lease',
    () async {
      await enroll(a, aPin, modules: {});
      await enroll(b, bPin);
      expect(await access.unlock(a, aPin), isTrue);
      final profile = access.active!;
      final cleanup = ControllerPersonalDateCleanup.offline(
        access,
        profile,
        RepositoryPersonalDateCleanup(store: store),
      );
      for (final (owner, resource) in [
        (a, TableNames.memoryTrace),
        (b, TableNames.memoryTrace),
        (a, TableNames.calendarEvents),
      ]) {
        await store.put(
          owner: owner,
          resource: resource,
          id: 'old',
          data: {'id': 'old', 'start_date': '2020-10-01'},
        );
      }
      const selection = {PersonalCleanupModule.memories};
      final cutoff = DateTime(2020, 11, 1);
      await expectLater(
        cleanup.run(cutoff, modules: {PersonalCleanupModule.games}),
        throwsStateError,
      );
      final preview = await cleanup.run(cutoff, modules: selection);
      access.lock();
      expect(await access.unlock(b, bPin), isTrue);
      await expectLater(
        cleanup.run(cutoff, modules: selection, confirmedToken: preview.token),
        throwsStateError,
      );
      access.lock();
      expect(await access.unlock(a, aPin), isTrue);
      final current = ControllerPersonalDateCleanup.offline(
        access,
        access.active!,
        RepositoryPersonalDateCleanup(store: store),
      );
      final fresh = await current.run(
        cutoff,
        modules: {
          PersonalCleanupModule.memories,
          PersonalCleanupModule.accounting,
        },
      );
      final result = await current.run(
        cutoff,
        modules: {
          PersonalCleanupModule.memories,
          PersonalCleanupModule.accounting,
        },
        confirmedToken: fresh.token,
      );
      expect(result.changedModules, selection);
      expect(
        await store.readOnlyRow(
          owner: a,
          resource: TableNames.memoryTrace,
          id: 'old',
        ),
        isNull,
      );
      expect(
        await store.readOnlyRow(
          owner: b,
          resource: TableNames.memoryTrace,
          id: 'old',
        ),
        isNotNull,
      );
      expect(
        await store.readOnlyRow(
          owner: a,
          resource: TableNames.calendarEvents,
          id: 'old',
        ),
        isNotNull,
      );
    },
  );

  test(
    'offline ledger thumbnails are durable and cannot replace newer images',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final profile = access.active!;
      final records = ControllerOfflineRecords(access, profile, store: store);
      final original = image.encodePng(image.Image(width: 300, height: 150));
      final encoded = base64Encode(original);
      for (final kind in [
        OfflineRecordKind.accounting,
        OfflineRecordKind.points,
      ]) {
        const id = 'legacy';
        final ref = stringMapStoreFactory
            .store('records')
            .record('$a::${kind.resource}::$id');
        await store.put(
          owner: a,
          resource: kind.resource,
          id: id,
          data: {
            'id': id,
            'account': 'Legacy',
            'is_valid': true,
            'master_graph_url': encoded,
          },
        );
        final before = await ref.get(db);
        expect(await records.accountImages(kind, id).original(), original);
        String? thumbnail;
        for (var i = 0; i < 100 && thumbnail == null; i++) {
          final row = await store.readOnlyRow(
            owner: a,
            resource: kind.resource,
            id: id,
          );
          thumbnail = row?['thumbnail_base64'] as String?;
          if (thumbnail == null) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        }
        expect(ModelAccountThumbnail.longestEdge(thumbnail), 300);
        expect(
          await records.accountImages(kind, id).thumbnail(),
          base64Decode(thumbnail!),
        );
        final after = await ref.get(db);
        expect(after?['updated_at'], before?['updated_at']);
        expect(after?['sync_state'], before?['sync_state']);

        await store.put(
          owner: a,
          resource: kind.resource,
          id: id,
          data: {
            'id': id,
            'account': 'Legacy',
            'is_valid': true,
            'master_graph_url': 'replacement',
            'thumbnail_base64': 'new cover',
          },
        );
        await store.backfillLocalLedgerThumbnail(
          owner: a,
          profile: profile,
          resource: kind.resource,
          id: id,
          expectedImage: encoded,
          expectedThumbnail: thumbnail,
          thumbnail: 'stale cover',
          assertCurrent: () => access.assertActive(profile),
        );
        await store.backfillLocalLedgerThumbnail(
          owner: a,
          profile: profile,
          resource: kind.resource,
          id: id,
          expectedImage: 'replacement',
          expectedThumbnail: thumbnail,
          thumbnail: 'stale cover',
          assertCurrent: () => access.assertActive(profile),
        );
        final row = await store.readOnlyRow(
          owner: a,
          resource: kind.resource,
          id: id,
        );
        expect(row?['master_graph_url'], 'replacement');
        expect(row?['thumbnail_base64'], 'new cover');
        expect(records.imageRevision(kind, id), 0);
        await records
            .accountImages(kind, id)
            .save(XFile.fromData(original, mimeType: 'image/png'), () => true);
        expect(records.imageRevision(kind, id), 1);
        expect(records.imageRevision(kind, 'other'), 0);
        expect(await records.accountImages(kind, id).thumbnail(), isNotEmpty);
      }
    },
  );

  testWidgets(
    'offline linked ledger returns to memory detail, which closes on lock',
    (tester) async {
      await tester.runAsync(() async {
        await enroll(a, aPin);
        expect(await access.unlock(a, aPin), isTrue);
        await store.put(
          owner: a,
          resource: OfflineRecordKind.memories.resource,
          id: 'memory',
          data: {
            'id': 'memory',
            'name': 'A private memory',
            'start_date': '2026-12-01',
          },
        );
        await store.put(
          owner: a,
          resource: OfflineRecordKind.accounting.resource,
          id: 'wallet',
          data: {
            'id': 'wallet',
            'account': 'Wallet',
            'is_valid': true,
            'main_currency': 'TWD',
          },
        );
        await store.put(
          owner: b,
          resource: OfflineRecordKind.accounting.resource,
          id: 'foreign-wallet',
          data: {
            'id': 'foreign-wallet',
            'account': 'Other owner wallet',
            'is_valid': true,
            'main_currency': 'JPY',
          },
        );
        await store.put(
          owner: a,
          resource: OfflineRecordKind.accountingEntry.resource,
          id: 'entry',
          data: {
            'id': 'entry',
            'account_id': 'wallet',
            'description': 'Linked entry',
            'date': '2026-12-01',
            'value': -20,
            'currency': 'TWD',
          },
        );
      });

      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 120));
        }
      }

      final auth = ControllerAuth();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ModelAuthView(auth)),
            ChangeNotifierProvider(
              create: (_) => ProviderLocale(locale: const Locale('en')),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PageOfflineWorkspace(access: access, profile: access.active!),
          ),
        ),
      );
      await settle();
      tester
          .widget<PageSelectorControl>(find.byType(PageSelectorControl))
          .onChanged(PageType.memoryTrace);
      await settle();
      tester.widget<WidgetsMemoryCard>(find.byType(WidgetsMemoryCard)).onTap!();
      await settle();
      final detailFinder = find.byType(WidgetsMemoryDialog);
      final sourceRoute = ModalRoute.of(tester.element(detailFinder));
      Future<void> pickWallet() async {
        tester.widget<WidgetsMemoryDialog>(detailFinder).onAccounting!();
        await settle();
        final picker = find.byKey(const ValueKey('linked-ledger-picker'));
        final wallet = find.byKey(
          const ValueKey(('linked-ledger-account', 'wallet')),
        );
        expect(picker, findsOneWidget);
        expect(
          find.descendant(of: wallet, matching: find.text('TWD')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: picker,
            matching: find.text('Other owner wallet'),
          ),
          findsNothing,
        );
        await tester.tap(wallet);
        await settle();
      }

      await pickWallet();
      expect(find.byType(WidgetsLedgerDetailAppBar), findsOneWidget);
      final loc = lookupAppLocalizations(const Locale('en'));
      expect(find.text('A private memory'), findsOneWidget);
      expect(find.text('Dec 1, 2026'), findsOneWidget);
      expect(find.text('${loc.accountName} · Wallet'), findsOneWidget);
      expect(find.text(loc.ledgerAllAccountEntries), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle();
      expect(ModalRoute.of(tester.element(detailFinder)), same(sourceRoute));

      // Remove the source beneath an open ledger without locking the device.
      await pickWallet();
      expect(find.byType(WidgetsLedgerDetailAppBar), findsOneWidget);
      sourceRoute!.navigator!.removeRoute(sourceRoute);
      await settle();
      expect(
        find.byType(WidgetsLedgerDetailAppBar, skipOffstage: false),
        findsNothing,
      );
      expect(access.active?.account, a);
      expect(find.byType(WidgetsMemoryCard), findsOneWidget);
      await tester.runAsync(() async {
        final stored = await store.readOnlyRow(
          owner: a,
          resource: OfflineRecordKind.accountingEntry.resource,
          id: 'entry',
        );
        expect(stored?['value'], -20);
      });

      tester.widget<WidgetsMemoryCard>(find.byType(WidgetsMemoryCard)).onTap!();
      await settle();
      expect(find.byType(WidgetsMemoryDialog), findsOneWidget);

      access.lock();
      await settle();
      expect(
        find.byType(WidgetsMemoryDialog, skipOffstage: false),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'offline linked account uses the selected category and currency',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final account = await records.createLinkedLedger(
        OfflineRecordKind.accounting,
        AccountCategory.project,
        'Trip wallet',
        eventId: 'trip-event',
        currency: 'JPY',
      );
      expect(account.id, 'trip-event');
      expect(account.currency, 'JPY');
      final stored = await store.readOnlyRow(
        owner: a,
        resource: TableNames.accountingAccount,
        id: account.id,
      );
      expect(stored?['created_by'], a);
      expect(stored?['category'], 'project');
      expect(stored?['main_currency'], 'JPY');
      expect(
        await store.readOnlyRow(
          owner: b,
          resource: TableNames.accountingAccount,
          id: account.id,
        ),
        isNull,
      );
    },
  );

  test('offline linked ledgers reopen before any detail is written', () async {
    await enroll(a, aPin);
    expect(await access.unlock(a, aPin), isTrue);
    final records = ControllerOfflineRecords(
      access,
      access.active!,
      store: store,
    );
    const eventId = 'new-event';
    for (final kind in [
      OfflineRecordKind.accounting,
      OfflineRecordKind.points,
    ]) {
      expect(await records.linkedLedger(kind, eventId), isNull);
      final created = await records.createLinkedLedger(
        kind,
        AccountCategory.personal,
        'Event account',
        eventId: eventId,
      );
      expect(created.id, eventId);
      final reopened = await records.linkedLedger(kind, eventId);
      expect(reopened?.id, created.id);
      final choices = await records.readLinkableLedgerAccounts(
        kind,
        category: AccountCategory.personal,
        search: 'Event',
        offset: 0,
        limit: 20,
      );
      expect(choices.single.id, eventId);
      expect(choices.single.name, 'Event account');
      expect(
        await _readWorkspaceRows(records, kind.child!, parentId: eventId),
        isEmpty,
      );
      await expectLater(
        records.createLinkedLedger(
          kind,
          AccountCategory.personal,
          'Different name',
          eventId: eventId,
        ),
        throwsStateError,
      );
      expect(
        (await records.linkedLedger(kind, eventId))?.name,
        'Event account',
      );
    }
    access.lock();
    await enroll(b, bPin);
    expect(await access.unlock(b, bPin), isTrue);
    final other = ControllerOfflineRecords(
      access,
      access.active!,
      store: store,
    );
    expect(
      await other.linkedLedger(OfflineRecordKind.accounting, eventId),
      isNull,
    );
    await expectLater(
      records.linkedLedger(OfflineRecordKind.accounting, eventId),
      throwsStateError,
    );
  });

  testWidgets('offline menu opens the shared cleanup page and lock closes it', (
    tester,
  ) async {
    final profile = await tester.runAsync(() async {
      await enroll(a, aPin, modules: {});
      expect(await access.unlock(a, aPin), isTrue);
      return access.active!;
    });
    final auth = ControllerAuth(localStore: store);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ModelAuthView(auth)),
          ChangeNotifierProvider(
            create: (_) => ProviderLocale(locale: const Locale('en')),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PageOfflineWorkspace(access: access, profile: profile!),
        ),
      ),
    );
    Future<void> settleRoute() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }

    await settleRoute();
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.tap(
      find.descendant(
        of: find.byType(UserMenuButton),
        matching: find.byType(PopupMenuButton<String>),
      ),
    );
    await settleRoute();
    await tester.tap(
      find.widgetWithText(PopupMenuItem<String>, loc.dataStorageTitle),
    );
    await settleRoute();
    final cleanup = find.byType(SubscriptionDataCleanup);
    expect(cleanup, findsOneWidget);
    expect(
      find.text('${loc.exportExcel} · ${loc.dataStorageLocal}'),
      findsOneWidget,
    );
    expect(find.text(loc.dataStorageCloud), findsNothing);
    expect(find.text(loc.storageSettingsReconnectToTransfer), findsOneWidget);
    final byDate = find.descendant(
      of: cleanup,
      matching: find.text(loc.dataCleanupByDate),
    );
    await tester.ensureVisible(byDate);
    await settleRoute();
    await tester.tap(byDate);
    await settleRoute();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    final datePicker = tester.element(find.byType(DatePickerDialog));
    await tester.tap(
      find.text(MaterialLocalizations.of(datePicker).okButtonLabel),
    );
    await settleRoute();
    await tester.tap(find.widgetWithText(CheckboxListTile, loc.memoryTrace));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, loc.continueLabel));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await settleRoute();
      if (find.text(loc.dataCleanupDateNothing).evaluate().isNotEmpty) break;
    }
    final review = find.widgetWithText(AlertDialog, loc.dataCleanupByDate);
    expect(
      find.descendant(of: review, matching: find.text(loc.dataStorageLocal)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: review, matching: find.text(loc.dataStorageCloud)),
      findsNothing,
    );
    expect(find.text(loc.dataCleanupDateNothing), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, loc.dataCleanupConfirmTitle),
      findsNothing,
    );
    access.lock();
    await settleRoute();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(
      find.byType(SubscriptionDataCleanup, skipOffstage: false),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('offline homepage opens its saved target without a summary', (
    tester,
  ) async {
    final failingStore = _HomeSummaryFailureStore(db);
    final session = ControllerOfflineAccess(
      RepositoryOfflineProfiles(failingStore),
    );
    addTearDown(session.dispose);
    final auth = ControllerAuth();
    addTearDown(auth.dispose);
    const kind = OfflineRecordKind.accounting;
    await tester.runAsync(() async {
      await enroll(a, aPin);
      expect(await session.unlock(a, aPin), isTrue);
      for (final (id, name) in [
        ('old-wallet', 'Old wallet'),
        ('new-wallet', 'New wallet'),
      ]) {
        await store.put(
          owner: a,
          resource: kind.resource,
          id: id,
          data: {'id': id, 'account': name, 'is_valid': true},
        );
      }
      final records = ControllerOfflineRecords(session, session.active!);
      try {
        await records.selectHomeLedger(kind, 'old-wallet');
      } finally {
        records.dispose();
      }
    });
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ModelAuthView(auth)),
          ChangeNotifierProvider(
            create: (_) => ProviderLocale(locale: const Locale('en')),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PageOfflineWorkspace(access: session, profile: session.active!),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    await settle();
    DashboardLedgerCard card() => tester
        .widgetList<DashboardLedgerCard>(find.byType(DashboardLedgerCard))
        .firstWhere((card) => !card.points);
    expect(card().state.accountId, 'old-wallet');
    card().onExpansionChanged(true);
    await settle();
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.widgetWithText(ActionChip, 'Old wallet'));
    await settle();
    final old = find.byKey(
      const ValueKey('dashboard-account-option:own:old-wallet'),
    );
    final next = find.byKey(
      const ValueKey('dashboard-account-option:own:new-wallet'),
    );
    expect(
      find.descendant(of: old, matching: find.text(loc.dashboardAccountInUse)),
      findsOneWidget,
    );
    await tester.tap(next);
    await settle();
    expect(card().state.accountId, 'new-wallet');
    expect(card().state.summary.failed, isTrue);
    expect(card().state.today, isNull);
    await tester.tap(find.widgetWithText(ActionChip, 'New wallet'));
    await settle();
    expect(
      find.descendant(of: next, matching: find.text(loc.dashboardAccountInUse)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: old, matching: find.text(loc.dashboardAccountInUse)),
      findsNothing,
    );
    await tester.binding.handlePopRoute();
    await settle();
    final reads = failingStore.newWalletSummaryReads;
    failingStore.failNewWallet = false;
    await tester.runAsync(() => card().onRetrySummary());
    await settle();
    expect(failingStore.newWalletSummaryReads, reads + 1);
    expect(card().state.accountId, 'new-wallet');
    expect(card().state.summary.failed, isFalse);
    await tester.runAsync(() async => card().onOpen!());
    await settle();
    expect(find.byType(WidgetsLedgerDetailAppBar), findsOneWidget);
    expect(find.text('New wallet'), findsOneWidget);
    expect(find.text('Old wallet'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final points in [false, true]) {
    testWidgets('system back restores offline ledger search (points=$points)', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await enroll(a, aPin);
        expect(await access.unlock(a, aPin), isTrue);
        await store.put(
          owner: a,
          resource: points
              ? OfflineRecordKind.points.resource
              : OfflineRecordKind.accounting.resource,
          id: 'wallet',
          data: {'id': 'wallet', 'account': 'Wallet', 'is_valid': true},
        );
      });
      final nav = GlobalKey<NavigatorState>();
      final auth = ControllerAuth();
      addTearDown(auth.dispose);
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 150));
        }
      }

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ModelAuthView(auth)),
            ChangeNotifierProvider(
              create: (_) => ProviderLocale(locale: const Locale('en')),
            ),
          ],
          child: MaterialApp(
            navigatorKey: nav,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SizedBox.shrink(),
          ),
        ),
      );
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PageOfflineWorkspace(access: access, profile: access.active!),
        ),
      );
      await settle();
      tester
          .widget<PageSelectorControl>(find.byType(PageSelectorControl))
          .onChanged(points ? PageType.pointsRecord : PageType.accountRecords);
      await settle();
      final search = find.byType(WidgetsAccountSearchField);
      await tester.enterText(
        find.descendant(of: search, matching: find.byType(TextField)),
        'Wallet',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await settle();
      tester
          .widget<WidgetsLedgerAccountCard>(
            find.byType(WidgetsLedgerAccountCard),
          )
          .onOpen();
      await settle();
      expect(find.byType(WidgetsLedgerDetailAppBar), findsOneWidget);
      final loc = lookupAppLocalizations(const Locale('en'));
      expect(find.byTooltip('${loc.offlineModeLabel} · $a'), findsOneWidget);
      expect(find.text(loc.offlineWorkspaceHint), findsNothing);
      await tester.tap(find.text(loc.manualEntry));
      await settle();
      expect(find.text(loc.cancel), findsOneWidget);
      await tester.tap(find.text(loc.cancel));
      await settle();
      await tester.binding.handlePopRoute();
      await settle();
      expect(find.byType(WidgetsLedgerDetailAppBar), findsNothing);
      expect(
        tester.widget<WidgetsAccountSearchField>(search).controller.text,
        'Wallet',
      );
      expect(find.byType(WidgetsLedgerAccountCard), findsOneWidget);
      expect(nav.currentState!.canPop(), isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  test(
    'offline catalog preserves order and includes only cleared map practice',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      await store.writeGameCatalogSnapshot(
        a,
        version: 'v1',
        rows: [
          {
            'id': 'social',
            'game_name': 'Social',
            'game_type': 'Games',
            'level': 1,
          },
          {
            'id': 'word-2',
            'game_name': 'Word Searching',
            'game_type': 'Games',
            'level': 2,
          },
          {
            'id': 'puzzle',
            'game_name': 'Puzzle Map',
            'game_type': 'STEAM',
            'level': 1,
          },
          {
            'id': 'word-1',
            'game_name': 'Word Searching',
            'game_type': 'Games',
            'level': 1,
          },
        ],
      );
      final service = ServiceOfflineGame(access, access.active!, store: store);
      final games = await service.fetchGames();
      expect(
        games.where((game) => !isGamePracticeId(game.id)).map((g) => g.id),
        ['social', 'word-1', 'word-2'],
      );
      expect(games.any((game) => isGamePracticeId(game.id)), isTrue);
      expect(games.map((g) => g.gameName), isNot(contains('Speaking')));
      final practice = {
        for (final game in games.where((game) => isGamePracticeId(game.id)))
          game.gameName: game.gameType,
      };
      expect(practice['Mario Translation'], 'Flame');
      expect(practice['English RPG Adventure'], 'Matching Game');
      expect(practice['Scratch (Maze)'], 'STEAM');
      expect(
        games.where((g) => g.gameName == 'Puzzle Map').map((g) => g.level),
        [3, 22],
      );
    },
  );

  test(
    'event ledger index tracks edits and grouped totals span all pages',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final account = OfflineRecordKind.accounting.resource;
      final details = OfflineRecordKind.accountingEntry.resource;
      await store.put(
        owner: a,
        resource: account,
        id: 'wallet',
        data: {'id': 'wallet', 'account': 'Wallet', 'is_valid': true},
      );
      for (var i = 0; i < 45; i++) {
        final id = 'line-$i';
        await store.put(
          owner: a,
          resource: details,
          id: id,
          data: {
            'id': id,
            'account_id': 'wallet',
            'event_id': i < 2 ? 'linked' : 'other',
            'currency': i == 44 ? 'USD' : 'TWD',
            'value': 10,
          },
        );
      }
      final first = await records.readWorkspaceLedgerPage(
        OfflineRecordKind.accountingEntry,
        parentId: 'wallet',
        filter: const LedgerExplorerFilter(currency: 'TWD'),
        offset: 0,
      );
      expect(first.rows, hasLength(40));
      expect(first.nextOffset, 40);
      expect(first.totals, (positive: 440, negative: 0));
      final next = await records.readWorkspaceLedgerPage(
        OfflineRecordKind.accountingEntry,
        parentId: 'wallet',
        filter: const LedgerExplorerFilter(currency: 'TWD'),
        offset: first.nextOffset!,
      );
      expect(next.rows, hasLength(5));
      expect(next.nextOffset, isNull);
      expect(next.totals, isNull);
      expect(
        (await records.linkedLedger(
          OfflineRecordKind.accounting,
          'linked',
        ))?.id,
        'wallet',
      );
      await records.delete(OfflineRecordKind.accountingEntry, 'line-0');
      expect(
        await records.linkedLedger(OfflineRecordKind.accounting, 'linked'),
        isNotNull,
      );
      await records.save(
        OfflineRecordKind.accountingEntry,
        {'event_id': 'new-link'},
        id: 'line-1',
        parentId: 'wallet',
      );
      expect(
        await records.linkedLedger(OfflineRecordKind.accounting, 'linked'),
        isNull,
      );
      expect(
        await records.linkedLedger(OfflineRecordKind.accounting, 'new-link'),
        isNotNull,
      );
    },
  );

  test(
    'PIN linked accounts rank eligible details by date and ID after edits',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      for (final kind in [
        OfflineRecordKind.accounting,
        OfflineRecordKind.points,
      ]) {
        Future<void> account(String id, bool valid) => store.put(
          owner: a,
          resource: kind.resource,
          id: id,
          data: {'id': id, 'account': id, 'is_valid': valid},
        );
        Future<void> detail(String id, String account, String date) =>
            store.put(
              owner: a,
              resource: kind.child!.resource,
              id: id,
              data: {
                'id': id,
                'account_id': account,
                'event_id': 'trip',
                'date': date,
                'value': 3,
              },
            );
        Future<Object?> selected() async =>
            (await records.linkedLedger(kind, 'trip'))?.id;
        await account('earlier', true);
        await account('later', true);
        await account('disabled', false);
        await detail('detail-1', 'earlier', '2026-10-19');
        await detail('detail-2', 'later', '2026-10-19');
        await detail('detail-3', 'disabled', '2026-10-20');
        expect(await selected(), 'later');
        await detail('detail-1', 'earlier', '2026-10-21');
        expect(await selected(), 'earlier');
        await account('trip', true);
        expect(await selected(), 'trip');
      }
    },
  );

  for (final kind in [
    OfflineRecordKind.accountingEntry,
    OfflineRecordKind.pointsEntry,
  ]) {
    test('${kind.name} uses reserved and date order across pages', () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      Future<void> put(String id, String? date, {bool reserved = false}) =>
          store.put(
            owner: a,
            resource: kind.resource,
            id: id,
            data: {
              'id': id,
              'account_id': 'wallet',
              'date': ?date,
              'primary_category': reserved ? reservedRecordCategory : 'normal',
              'value': reserved ? -5 : 1,
              if (reserved) ...{
                'description': 'Adjustment\nFull local notes',
                'group': 'Opening balance',
              },
            },
          );
      final dated = List.generate(
        42,
        (i) => 'row-${i.toString().padLeft(2, '0')}',
      );
      for (final id in dated) {
        await put(id, '2026-11-01T08:00:00+08:00');
      }
      await put('backdated', '2024-01-01');
      await put('undated', null);
      await put('reserved', '2020-01-01', reserved: true);
      final first = await records.readWorkspaceLedgerPage(
        kind,
        parentId: 'wallet',
        filter: const LedgerExplorerFilter(),
        offset: 0,
      );
      final next = await records.readWorkspaceLedgerPage(
        kind,
        parentId: 'wallet',
        filter: const LedgerExplorerFilter(),
        offset: first.nextOffset!,
      );
      expect([...first.rows, ...next.rows].map((row) => row.display!.id), [
        'reserved',
        ...dated.reversed,
        'backdated',
        'undated',
      ]);
      expect(first.rows.first.display!.primaryCategory, reservedRecordCategory);
      expect(first.rows.first.display!.value, -5);
      expect(
        first.rows.first.display!.description,
        'Adjustment\nFull local notes',
      );
      expect(first.rows.first.display!.secondaryCategory, 'Opening balance');
      expect(next.rows.last.display!.secondaryCategory, isNull);
      expect(
        first.rows.first.display!.points,
        kind == OfflineRecordKind.pointsEntry,
      );
      expect(next.rows.last.display!.date, isNull);
      expect(next.rows.last.source['account_id'], 'wallet');
      expect(first.totals, (positive: 44, negative: -5));
      expect(next.totals, isNull);
      expect(next.nextOffset, isNull);
    });
  }

  test(
    'currency refresh retries the persisted value without changing the viewport',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final pages = ControllerLedgerPagination<OfflineLedgerPageRow>(
        canRead: () => identical(records.profile, access.active),
        accessChanges: access,
      );
      addTearDown(records.dispose);
      addTearDown(pages.dispose);
      const kind = OfflineRecordKind.accounting;
      Future<void> publish(String currency) => store.put(
        owner: a,
        resource: kind.resource,
        id: 'wallet',
        data: {'id': 'wallet', 'account': 'Wallet', 'main_currency': currency},
      );
      await publish('TWD');
      await pages.start(
        (offset) => records.readWorkspaceLedgerPage(
          kind,
          offset: offset,
          filter: const LedgerExplorerFilter(keyword: 'wallet'),
        ),
        scope: 'wallet',
      );
      final viewport = pages.viewportRevision;
      var summaries = 0;
      Future<void> refresh() => records.refreshAfterAccountingCurrencyChange(
        'wallet',
        pages: pages,
        isCurrent: () => true,
        refreshSummary: (_) async {
          if (++summaries == 1) throw StateError('Summary unavailable');
        },
      );
      await publish('USD');
      await expectLater(refresh(), throwsStateError);
      expect(pages.page!.rows.single.source['main_currency'], 'USD');
      await publish('EUR');
      await refresh();
      expect(pages.page!.rows.single.source['main_currency'], 'EUR');
      expect(pages.viewportRevision, same(viewport));
      expect(summaries, 2);
    },
  );

  test('offline entry edit publishes before reading complete totals', () async {
    await enroll(a, aPin);
    expect(await access.unlock(a, aPin), isTrue);
    final records = ControllerOfflineRecords(
      access,
      access.active!,
      store: store,
    );
    final pages = ControllerLedgerPagination<OfflineLedgerPageRow>(
      canRead: () => identical(records.profile, access.active),
      accessChanges: access,
    );
    addTearDown(records.dispose);
    addTearDown(pages.dispose);
    const kind = OfflineRecordKind.pointsEntry;
    const filter = LedgerExplorerFilter(category: 'task');
    await store.put(
      owner: a,
      resource: kind.parent!.resource,
      id: 'wallet',
      data: {'id': 'wallet', 'account': 'Wallet', 'category': 'personal'},
    );
    for (final id in ['edited', 'keep']) {
      await store.put(
        owner: a,
        resource: kind.resource,
        id: id,
        data: {
          'id': id,
          'account_id': 'wallet',
          'date': '2026-01-01',
          'primary_category': 'task',
          'value': 1,
        },
      );
    }
    Completer<LedgerExplorerPage<OfflineLedgerPageRow>>? hold;
    await pages.start(
      (offset) =>
          hold?.future ??
          records.readWorkspaceLedgerPage(
            kind,
            filter: filter,
            offset: offset,
            parentId: 'wallet',
          ),
      scope: 'wallet/task',
    );
    final viewport = pages.viewportRevision;
    hold = Completer();
    await records.saveWorkspaceLedgerEntry(
      kind,
      id: 'edited',
      accountId: 'wallet',
      fields: {'primary_category': 'other', 'value': 4},
      isCurrent: () => identical(records.profile, access.active),
      filter: () => filter,
      pages: pages,
    );
    expect(pages.loading, true);
    expect(pages.page!.rows.map((row) => row.source['id']), ['keep']);
    hold.completeError(StateError('temporary read failure'));
    await Future<void>.delayed(Duration.zero);
    hold = null;
    await pages.retry();
    expect(pages.viewportRevision, same(viewport));
    expect(pages.page!.totals, (positive: 1, negative: 0));
    final stored = await records.readDetail(kind, 'edited', parentId: 'wallet');
    expect(stored['value'], 4);
  });

  test(
    'device memory insert is atomic and preserves an existing memory',
    () async {
      Future<bool> insert(String account, String name) =>
          store.insertMemoryIfAbsent(
            owner: account,
            id: 'same-schedule',
            data: {'id': 'same-schedule', 'name': name},
            assertCurrent: () {},
          );
      expect(
        await Future.wait([
          insert(a, 'Original'),
          insert(a, 'Do not overwrite'),
        ]),
        [true, false],
      );
      expect(await insert(b, 'Other account'), isTrue);
      final row = await store.readOnlyRow(
        owner: a,
        resource: OfflineRecordKind.memories.resource,
        id: 'same-schedule',
      );
      expect(row!['name'], 'Original');
    },
  );

  test(
    'device export pages project fields and preserve sub-event text',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final profile = access.active!;
      final resource = OfflineRecordKind.memories.resource;
      for (var i = 0; i < 130; i++) {
        final id = 'export-$i';
        await store.put(
          owner: a,
          resource: resource,
          id: id,
          data: {
            'id': id,
            'name': 'Memory $i',
            'master_graph_url': 'image',
            'sub_events': [
              {'name': 'Child', 'master_graph_url': 'image'},
            ],
          },
        );
      }
      final rows = await RepositoryLocalPersonalExportRows(store).read(
        owner: profile.account,
        resources: [resource],
        confirmAccess: () => access.confirmActive(profile),
        requireResource: profile.requireResource,
      );
      expect(rows, hasLength(130));
      for (final entry in rows) {
        final row = entry['record'] as Map;
        expect(row.containsKey('master_graph_url'), isFalse);
        expect(row['sub_events'], [
          {'name': 'Child'},
        ]);
      }
    },
  );

  test('offline modules fail closed and respect grant end dates', () async {
    await enroll(
      a,
      aPin,
      modules: {'game': DateTime.now().subtract(const Duration(minutes: 1))},
    );
    expect(await access.unlock(a, aPin), isTrue);
    final profile = access.active!;
    final records = ControllerOfflineRecords(access, profile, store: store);
    expect(
      await _readWorkspaceRows(records, OfflineRecordKind.accounting),
      isEmpty,
    );
    await expectLater(
      _readWorkspaceRows(records, OfflineRecordKind.points),
      throwsStateError,
    );
    await expectLater(
      records.save(OfflineRecordKind.points, {'account': 'no'}),
      throwsStateError,
    );
    await expectLater(
      ServiceOfflineGame(access, profile).fetchGames(),
      throwsStateError,
    );
  });

  test(
    'device holidays reuse language and year without a network call',
    () async {
      await store.writeDeviceHolidayYear('zh', 2026, [
        {'date': '2026-12-25', 'summary': '節日'},
      ]);
      final start = DateTime(2026, 12, 24);
      final end = DateTime(2027, 1, 2);
      final zh = await ServiceCalendar.readDeviceHolidays(
        store,
        start,
        end,
        const Locale('zh'),
      );
      expect(zh.events.single.name, '節日');
      expect(zh.events.single.isHoliday, isTrue);
      expect(zh.available, isFalse);
      await store.writeDeviceHolidayYear('zh', 2027, []);
      final complete = await ServiceCalendar.readDeviceHolidays(
        store,
        start,
        end,
        const Locale('zh'),
      );
      expect(complete.available, isTrue);
      expect(complete.events.single.name, '節日');
      expect(
        (await ServiceCalendar.readDeviceHolidays(
          store,
          start,
          end,
          const Locale('en'),
        )).events,
        isEmpty,
      );
    },
  );

  test(
    'PIN proof survives cloud storage and reset restores access only after revalidation',
    () async {
      const id = 'id:alice@example.test';
      await enroll(a, aPin, userId: id);
      final original = (await store.offlineProfileRow(a))!;
      await store.setPreferredLocation(a, DataStorageLocation.cloud);
      await profiles.renew(
        a,
        id,
        eligible: false,
        planEnd: null,
        isCurrent: () => true,
      );
      final suspended = (await store.offlineProfileRow(a))!;
      expect(suspended['proof'], original['proof']);
      expect(suspended['salt'], original['salt']);
      expect(suspended['expires_at'], isNull);
      expect(await profiles.available(), isEmpty);
      expect(await access.unlock(a, aPin), isFalse);

      await store.setPreferredLocation(a, DataStorageLocation.local);
      await profiles.renew(
        a,
        id,
        eligible: true,
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(a, aPin), isTrue);
      access.lock();
      expect(await access.unlock(a, aPin), isTrue);
      access.lock();

      await store.setPreferredLocation(a, DataStorageLocation.cloud);
      await profiles.enroll(
        account: a,
        userId: id,
        pin: bPin,
        planEnd: null,
        eligible: false,
        isCurrent: () => true,
      );
      expect(await access.unlock(a, bPin), isFalse);
      await store.setPreferredLocation(a, DataStorageLocation.local);
      await profiles.renew(
        a,
        id,
        eligible: true,
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(a, aPin), isFalse);
      expect(await access.unlock(a, bPin), isTrue);
    },
  );

  test(
    'offline memory searches all pages, appends matches and resets paging',
    () async {
      const kind = OfflineRecordKind.memories;
      final day = DateTime(2026, 12, 1);
      for (var i = 0; i < 43; i++) {
        final id = 'memory-$i';
        final date = day.subtract(Duration(days: i));
        await store.put(
          owner: a,
          resource: kind.resource,
          id: id,
          data: {
            'id': id,
            'name': id,
            'city': i < 41 ? '臺北市' : '臺南市',
            'start_date': date.toIso8601String(),
            'master_graph_url': 'photo-to-open-on-demand',
            if (i > 0)
              'sub_events': [
                {'name': 'Hidden keyword'},
              ],
          },
        );
      }
      await store.put(
        owner: b,
        resource: kind.resource,
        id: 'other',
        data: {
          'id': 'other',
          'name': 'Hidden',
          'start_date': day.toIso8601String(),
        },
      );
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final memoryStore = _MemoryReadStore(db);
      final controller = ControllerOfflineMemory(
        ControllerOfflineRecords(access, access.active!, store: memoryStore),
      );
      addTearDown(controller.dispose);
      Future<void> change(void Function() apply) async {
        final done = Completer<void>();
        void ready() {
          if (!controller.loading && !done.isCompleted) done.complete();
        }

        controller.addListener(ready);
        apply();
        await done.future.timeout(const Duration(seconds: 10));
        controller.removeListener(ready);
      }

      await change(
        () => controller.open((
          free: 'Free',
          pay: 'Paid',
          indoor: 'Indoor',
          outdoor: 'Outdoor',
        )),
      );
      expect(controller.events.first.id, 'memory-0');
      expect(controller.totalMatches, 43);
      expect(controller.cityCounts, {'台北': 41, '台南': 2});
      await change(() => controller.submitKeywords('hidden keyword'));
      expect(controller.events.length, 40);
      expect(controller.events.first.id, 'memory-1');
      expect(controller.paging.hasMore, isTrue);
      expect(controller.cityCounts, {'台北': 40, '台南': 2});
      final projection = await memoryStore.readOfflineMemoryPage(
        profile: access.active!,
        search: ModelOfflineMemorySearch(
          keywords: 'hidden keyword',
          labels: (
            free: 'Free',
            pay: 'Paid',
            indoor: 'Indoor',
            outdoor: 'Outdoor',
          ),
        ),
        offset: 0,
        includeCounts: false,
        limit: 1,
      );
      expect(projection.rows.single.keys, isNot(contains('sub_events')));
      expect(projection.rows.single.keys, isNot(contains('master_graph_url')));
      final firstPage = controller.events;
      memoryStore.failNext = true;
      await controller.loadMore();
      expect(controller.paging.failed, isTrue);
      expect(controller.paging.hasMore, isTrue);
      expect(controller.events, same(firstPage));
      await controller.loadMore();
      expect(controller.paging.failed, isFalse);
      expect(controller.events.map((event) => event.id).toSet().length, 42);
      expect(controller.events.last.id, 'memory-42');
      expect(controller.paging.hasMore, isFalse);
      final displayed = controller.events;
      memoryStore.failNext = true;
      await controller.refresh();
      expect(controller.events, same(displayed));
      expect(controller.error, isA<StateError>());
      final refresh = controller.refresh();
      expect(controller.loading, isTrue);
      expect(controller.events, same(displayed));
      await refresh;
      expect(controller.events.length, 42);
      expect(controller.events.last.id, 'memory-42');
      expect(controller.paging.hasMore, isFalse);
      expect(controller.error, isNull);
      final switched = change(() => controller.selectCity('台南'));
      expect(controller.events, isEmpty);
      await switched;
      expect(controller.events.map((e) => e.id), ['memory-41', 'memory-42']);
      expect(controller.cityCounts, {'台北': 40, '台南': 2});
      expect(controller.paging.hasMore, isFalse);
      final gate = Completer<void>();
      final captured = Completer<void>();
      final memoryAction = controller.captureDataScope();
      memoryStore.afterRead = () {
        captured.complete();
        return gate.future;
      };
      final incoming = controller.refresh();
      await captured.future;
      expect(memoryAction(), isTrue, reason: 'Refresh keeps views open');
      final readsBeforeCleanup = memoryStore.reads;
      await ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      ).delete(OfflineRecordKind.memories, 'memory-41');
      controller.invalidateAfterCleanup();
      expect(memoryAction(), isFalse, reason: 'Cleanup invalidates old views');
      expect(controller.events, isEmpty);
      expect(controller.hasSnapshot, isFalse);
      expect(controller.search.searchFilter.keywords, 'hidden keyword');
      expect(controller.selectedCity, '台南');
      expect(memoryStore.reads, readsBeforeCleanup);
      gate.complete();
      await incoming;
      expect(controller.events, isEmpty);
      await controller.refresh();
      expect(controller.events.map((event) => event.id), ['memory-42']);
      await change(() => controller.selectCity(null));
      await change(() => controller.updateEnd(DateTime(2026, 11, 21)));
      expect(controller.events.length, 32);
      expect(controller.events.first.id, 'memory-10');
      await change(controller.clear);
      expect(controller.events.first.id, 'memory-0');
      expect(controller.events.length, 40);
      expect(controller.paging.hasMore, isTrue);
      final refreshFailed = Completer<void>();
      void observeRefresh() {
        if (controller.error != null &&
            !controller.loading &&
            !refreshFailed.isCompleted) {
          refreshFailed.complete();
        }
      }

      controller.addListener(observeRefresh);
      memoryStore.failNext = true;
      await controller.deleteMemory('memory-0');
      expect(controller.events.any((event) => event.id == 'memory-0'), isFalse);
      await refreshFailed.future.timeout(const Duration(seconds: 10));
      controller.removeListener(observeRefresh);
      expect(controller.events.first.id, 'memory-1');
      await controller.refresh();
      expect(controller.error, isNull);
      expect(controller.events.first.id, 'memory-1');
      final stale = controller.refresh();
      access.lock();
      expect(controller.events, isEmpty);
      await stale;
      expect(controller.events, isEmpty);
    },
  );

  test(
    'offline totals and charts agree, refresh after edits and clear on lock',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final profile = access.active!;
      final records = ControllerOfflineRecords(access, profile, store: store);
      final service = ServiceOfflineRecordStatistics(access, profile);
      const account = OfflineRecordKind.accounting;
      const entry = OfflineRecordKind.accountingEntry;
      const id = 'offline-statistics';
      await store.put(
        owner: a,
        resource: account.resource,
        id: id,
        data: {'id': id, 'account': 'Wallet', 'main_currency': 'TWD'},
      );
      await store.put(
        owner: b,
        resource: account.resource,
        id: id,
        data: {'id': id, 'account': 'Other wallet', 'main_currency': 'TWD'},
      );
      final now = DateTime.now();
      Future<void> add(num amount, String currency, DateTime date) =>
          records.save(entry, {
            'date': date.toUtc().toIso8601String(),
            'value': amount,
            'currency': currency,
          }, parentId: id);
      await add(120, 'TWD', DateTime(now.year, now.month, now.day, 12));
      await add(-40, 'TWD', DateTime(now.year - 2, 1, 1));
      await add(200, 'USD', now);
      await add(7, 'TWD', DateTime(now.year, now.month + 1, 1));
      for (final history in [false, true]) {
        final controller = ControllerRecordStatistics(
          offline: service,
          accountId: id,
          kind: RecordStatisticsKind.accounting,
          history: history,
          currency: 'TWD',
        );
        try {
          await controller.load();
          expect(controller.error, isNull);
          expect(controller.data?.total, 87);
          expect(controller.data?.month, 120);
          expect(controller.data?.today, 120);
          if (history) expect(controller.data?.months.last.cumulative, 80);
          await records.save(entry, {
            'date': now.toUtc().toIso8601String(),
            'value': 5,
            'currency': 'TWD',
          }, parentId: id);
          await controller.load(force: true);
          expect(controller.data?.total, 92);
          final last = (await _readWorkspaceRows(
            records,
            entry,
            parentId: id,
          )).singleWhere((row) => row['value'] == 5);
          await records.delete(entry, last['id'] as String);
          if (history) {
            access.lock();
            expect(controller.data, isNull);
            await controller.load();
            expect(controller.data, isNull);
          }
        } finally {
          controller.dispose();
        }
      }
    },
  );

  testWidgets('locking the device closes an open statistics route', (
    tester,
  ) async {
    final now = DateTime.now();
    final previous = DateTime(now.year, now.month - 1, 15);
    await tester.runAsync(() async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      await store.put(
        owner: a,
        resource: OfflineRecordKind.accounting.resource,
        id: 'wallet',
        data: {'id': 'wallet', 'account': 'Wallet', 'main_currency': 'TWD'},
      );
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      await records.save(OfflineRecordKind.accountingEntry, {
        'date': previous.toUtc().toIso8601String(),
        'value': 25.125,
        'currency': 'TWD',
      }, parentId: 'wallet');
    });
    final service = ServiceOfflineRecordStatistics(access, access.active!);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => PageRecordStatistics(
                    accountId: 'wallet',
                    accountName: 'Wallet',
                    kind: RecordStatisticsKind.accounting,
                    offline: service,
                    currency: 'TWD',
                  ),
                ),
              ),
              child: const Text('Open chart'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open chart'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(PageRecordStatistics), findsOneWidget);
    final month = DateTime(previous.year, previous.month);
    final mark = find.byKey(ValueKey(('record-chart-month', month)));
    for (var i = 0; i < 20 && mark.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(mark, findsOneWidget);
    await tester.ensureVisible(mark);
    await tester.tap(mark);
    await tester.pump();
    final detail = find.byKey(ValueKey(('record-chart-value', month)));
    expect(tester.widget<Text>(detail).data, '25.125 TWD');
    access.lock();
    await tester.pump();
    expect(detail, findsNothing);
    await tester.pumpAndSettle();
    expect(
      find.byType(PageRecordStatistics, skipOffstage: false),
      findsNothing,
    );
    expect(find.text('Open chart'), findsOneWidget);
  });

  test(
    'shared memory editor saves full local rows and validates the owner',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      const id = 'memory-draft';
      final memory = EventItem.fromJson(
        json: const {
          'id': id,
          'account': b,
          'name': 'Memory',
          'country': 'TW',
          'start_date': '2026-12-01',
          'end_date': '2026-12-01',
          'master_graph_url': 'local-photo',
          'sub_events': [
            {'id': 'sub', 'name': 'Sub-event', 'start_date': '2026-12-01'},
          ],
        },
      );
      await records.saveMemory(memory, isNew: true);
      final row = await records.readDetail(OfflineRecordKind.memories, id);
      expect(row['account'], a);
      expect(row['end_date'], isNull);
      expect(row['master_graph_url'], 'local-photo');
      final copySource = await records.readEventDetail(
        OfflineRecordKind.memories,
        id,
      );
      expect(copySource.account, a);
      expect(copySource.masterGraphUrl, 'local-photo');
      expect(copySource.subEvents.single.name, 'Sub-event');
      await expectLater(
        records.saveMemory(memory, isNew: true),
        throwsStateError,
      );
      memory.masterGraphUrl = null;
      await records.saveMemory(memory, isNew: false);
      expect(
        (await records.readDetail(
          OfflineRecordKind.memories,
          id,
        ))['master_graph_url'],
        isNull,
      );
      access.lock();
      await expectLater(
        records.saveMemory(memory, isNew: false),
        throwsStateError,
      );
    },
  );

  test(
    'offline calendar memory uses the selected day and never silently replaces',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      const id = 'calendar-to-memory';
      await records.saveCalendarEvent(
        EventItem.fromJson(
          json: const {
            'id': id,
            'name': 'Trip',
            'start_date': '2026-12-01',
            'end_date': '2026-12-02',
            'master_graph_url': 'local-photo',
            'sub_events': [
              {'id': 'early', 'name': 'Day 1', 'start_date': '2026-12-01'},
              {'id': 'late', 'name': 'Day 2', 'start_date': '2026-12-02'},
            ],
          },
        ),
        isNew: true,
      );
      final day = DateTime(2026, 12, 2);
      expect(await records.calendarMemoryIds({id}), isEmpty);
      await records.addCalendarMemory(id, day, replaceExisting: false);
      final memory = await records.readDetail(OfflineRecordKind.memories, id);
      expect(memory['master_graph_url'], 'local-photo');
      expect(EventItem.fromJson(json: memory).subEvents.single.id, 'late');
      await expectLater(
        records.addCalendarMemory(id, day, replaceExisting: false),
        throwsStateError,
      );
      expect(
        (await records.readMemoryPage(
          emptyMemorySearch(),
          includeCounts: true,
          offset: 0,
        )).total,
        1,
      );
      await records.addCalendarMemory(
        id,
        DateTime(2026, 12, 1),
        replaceExisting: true,
      );
      final replaced = await records.readDetail(OfflineRecordKind.memories, id);
      expect(EventItem.fromJson(json: replaced).subEvents.single.id, 'early');
      access.lock();
      await expectLater(
        records.addCalendarMemory(id, day, replaceExisting: true),
        throwsStateError,
      );
    },
  );

  test(
    'offline puzzle bonus requires a playable local bank and saves no score',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final game = ServiceOfflineGame(access, access.active!, store: store);
      Future<bool> canOffer(
        PuzzleChallenge challenge, {
        String id = 'puzzle',
      }) async =>
          await ControllerPuzzleChallenge.prepareLaunch(
            service: game,
            offline: game,
            deviceOnly: true,
            gameId: id,
            challenge: challenge,
            isCurrent: () => game.isUnlocked,
          ) !=
          null;
      expect(await canOffer(PuzzleChallenge.translation), isFalse);
      for (var i = 0; i < 3; i++) {
        await store.put(
          owner: a,
          resource: GameQuestionSourceRules.translationTable,
          id: 'bonus-$i',
          data: {
            'id': 'bonus-$i',
            'question': 'Question $i',
            'answer': 'Answer $i',
            'group': '英翻中',
            'is_active': true,
            'level': 1,
          },
        );
      }
      expect(await canOffer(PuzzleChallenge.translation), isTrue);
      expect(await canOffer(PuzzleChallenge.speaking), isFalse);
      final practice = puzzlePracticeGameId('puzzle');
      expect(
        await canOffer(PuzzleChallenge.translation, id: practice),
        isFalse,
      );
      await game.saveUserGameScore(
        newUserName: a,
        newScore: 95,
        newGameId: practice,
        newIsPass: true,
      );
      expect(
        await store.readOnlyRows(owner: a, resource: TableNames.gameUser),
        isEmpty,
      );
      access.lock();
      expect(await canOffer(PuzzleChallenge.translation), isFalse);
    },
  );

  testWidgets('offline puzzle bonus can be skipped or opened locally', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      for (var i = 0; i < 3; i++) {
        await store.put(
          owner: a,
          resource: GameQuestionSourceRules.translationTable,
          id: 'optional-$i',
          data: {
            'id': 'optional-$i',
            'question': 'Question $i',
            'answer': 'Answer $i',
            'group': '英翻中',
            'is_active': true,
            'level': 1,
          },
        );
      }
    });
    final offline = ServiceOfflineGame(access, access.active!, store: store);
    Future<void> settle() async {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    final results = <bool?>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (puzzle) => Scaffold(
                      body: TextButton(
                        onPressed: () => finishPuzzleRound(
                          puzzle,
                          gameId: 'puzzle',
                          level: 3,
                          offline: offline,
                          gameName: 'Puzzle',
                          result: (score: 80, passed: true),
                        ),
                        child: const Text('Complete puzzle'),
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('Open puzzle'),
            ),
          ),
        ),
      ),
    );
    final loc = lookupAppLocalizations(const Locale('en'));
    for (final accept in [false, true]) {
      await tester.tap(find.text('Open puzzle'));
      await settle();
      await tester.tap(find.text('Complete puzzle'));
      await settle();
      expect(find.text(loc.puzzleChallengePrompt), findsOneWidget);
      expect(find.text(loc.gameScoreValue(80)), findsOneWidget);
      await tester.tap(
        find.text(accept ? loc.gameStart : loc.gameRoundBackToLevels),
      );
      await settle();
      if (accept) {
        final view = find.byType(PageGameTranslation);
        final game = tester.widget<PageGameTranslation>(view);
        expect(game.offlineSource, same(offline));
        expect(isGamePracticeId(game.gameId), isTrue);
        Navigator.pop(tester.element(view));
        await settle();
      }
      expect(find.text('Open puzzle'), findsOneWidget);
    }
    expect(results, [true, true]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'offline games play the unlocked account bank and save answers on device',
    () async {
      for (var i = 0; i < 4; i++) {
        await store.put(
          owner: a,
          resource: GameQuestionSourceRules.translationTable,
          id: 'q$i',
          data: {
            'id': 'q$i',
            'question': 'Question $i',
            'answer': 'Answer $i',
            'group': '英翻中',
            'is_active': i < 3,
            'level': 1,
          },
        );
      }
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final game = ServiceOfflineGame(access, access.active!, store: store);
      const title = 'Translation';
      expect(
        (await game.getQuestionBankAvailability(
          gameName: title,
          level: 1,
        )).questionCount,
        3,
      );
      final question = await game.fetchTranslationQuestion(a, 1, title);
      expect(question.options.toSet(), {'Answer 0', 'Answer 1', 'Answer 2'});
      expect(question.options, contains(question.correctAnswer));
      await game.submitTranslationAnswer(
        userName: a,
        questionId: question.questionId,
        answer: question.correctAnswer,
        isRightAnswer: true,
      );
      expect(
        (await store.readOnlyRows(
          owner: a,
          resource: 'game_translation_user',
        )).single['is_right'],
        true,
      );
      await store.put(
        owner: a,
        resource: GameQuestionSourceRules.translationTable,
        id: 'word-search',
        data: {
          'id': 'word-search',
          'question': 'blue sky',
          'answer': '藍天',
          'group': '英翻中Word',
          'is_active': true,
          'level': 1,
        },
      );
      const wordGame = 'Word Searching';
      expect(
        (await game.fetchGames()).map((item) => item.gameName),
        containsAll([
          wordGame,
          'Monomino',
          'Polyomino',
          'Scratch',
          'Scratch (Maze)',
        ]),
      );
      expect(
        (await game.getQuestionBankAvailability(
          gameName: wordGame,
          level: 1,
        )).canPlay,
        true,
      );
      final word = await game.fetchWordSearchQuestion(a, 1);
      expect(word.question, 'blue sky');
      await game.submitWordSearchAnswer(
        userName: a,
        questionId: word.questionId,
        answer: word.question,
        isRightAnswer: true,
      );
      expect(
        (await store.readOnlyRows(
          owner: a,
          resource: 'game_word_search_user',
        )).single['is_right'],
        true,
      );
      await expectLater(
        game.fetchTranslationQuestion(b, 1, title),
        throwsStateError,
      );
      await store.put(
        owner: a,
        resource: GameQuestionSourceRules.sentenceTable,
        id: 'sentence',
        data: {
          'id': 'sentence',
          'question': 'We_learn_together',
          'answer': 'We learn together',
          'group': 'ESL',
          'level': 1,
          'is_active': true,
        },
      );
      expect(
        (await game.getQuestionBankAvailability(
          gameName: 'Word and Sentence Builder',
          level: 1,
        )).canPlay,
        true,
      );
      final sentence = await game.fetchSentenceQuestion(a, 1);
      expect(sentence.options, ['We', 'learn', 'together']);
      await game.submitSentenceAnswer(
        userName: a,
        questionId: sentence.questionId,
        answer: sentence.correctAnswer,
        isRightAnswer: true,
      );
      expect(
        (await store.readOnlyRows(
          owner: a,
          resource: 'game_sentence_user',
        )).single['is_right'],
        true,
      );
      await store.put(
        owner: a,
        resource: GameQuestionSourceRules.grammarTable,
        id: 'grammar',
        data: {
          'id': 'grammar',
          'question': 'We ______ together.',
          'answer': 'learn',
          'options': 'learn_learns',
          'group': 'ESL',
          'level': 1,
          'is_active': true,
        },
      );
      expect(
        (await game.getQuestionBankAvailability(
          gameName: 'English RPG Adventure',
          level: 1,
        )).canPlay,
        true,
      );
      final grammar = await game.fetchGrammarQuestion(a, 1);
      expect(grammar.options, contains(grammar.correctAnswer));
      await game.submitGrammarAnswer(
        userName: a,
        questionId: grammar.questionId,
        answer: grammar.correctAnswer,
        isRightAnswer: true,
      );
      expect(
        (await store.readOnlyRows(
          owner: a,
          resource: 'game_grammar_user',
        )).single['is_right'],
        true,
      );
      access.lock();
      await expectLater(game.fetchGrammarQuestion(a, 1), throwsStateError);
    },
  );

  test('offline language games reuse and invalidate the active bank', () async {
    await enroll(a, aPin);
    expect(await access.unlock(a, aPin), isTrue);
    final tracked = _QuestionReadStore(db);
    final game = ServiceOfflineGame(access, access.active!, store: tracked);
    for (final (resource, gameName, fetch) in [
      (
        GameQuestionSourceRules.grammarTable,
        'English RPG Adventure',
        () async => (await game.fetchGrammarQuestion(a, 1)).correctAnswer,
      ),
      (
        GameQuestionSourceRules.sentenceTable,
        'Word and Sentence Builder',
        () async => (await game.fetchSentenceQuestion(a, 1)).correctAnswer,
      ),
    ]) {
      Future<void> write(String answer) => tracked.put(
        owner: a,
        resource: resource,
        id: 'question',
        data: {
          'id': 'question',
          'level': 1,
          'is_active': true,
          'question': 'We_learn',
          'answer': answer,
          'options': 'first_second',
        },
      );
      await write('first');
      expect(
        (await game.getQuestionBankAvailability(
          gameName: gameName,
          level: 1,
        )).canPlay,
        isTrue,
      );
      expect(await fetch(), 'first');
      expect(await fetch(), 'first');
      expect(tracked.reads[resource], 1);
      await write('second');
      expect(await fetch(), 'second');
      expect(tracked.reads[resource], 2);
      expect(await fetch(), 'second');
      expect(tracked.reads[resource], 2);
    }
    // Updating sentences must not discard the already loaded grammar bank.
    expect((await game.fetchGrammarQuestion(a, 1)).correctAnswer, 'second');
    expect(tracked.reads[GameQuestionSourceRules.grammarTable], 2);
    access.lock();
    await expectLater(game.fetchSentenceQuestion(a, 1), throwsStateError);
  });

  test(
    'offline translation variants and word search reuse isolated banks',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final tracked = _QuestionReadStore(db);
      final game = ServiceOfflineGame(access, access.active!, store: tracked);
      const resource = GameQuestionSourceRules.translationTable;
      Future<void> save(String id, String group, String answer) => tracked.put(
        owner: a,
        resource: resource,
        id: id,
        data: {
          'id': id,
          'group': group,
          'question': id,
          'answer': answer,
          'level': 1,
          'is_active': true,
        },
      );
      for (var i = 0; i < 3; i++) {
        await save('en$i', '英翻中', 'English $i');
        await save('jp$i', '日翻中', 'Japanese $i');
      }
      await save('word', '英翻中Word', 'words');
      const en = 'Translation (CH-EN)';
      const jp = 'Translation (CH-JP)';
      await game.getQuestionBankAvailability(gameName: en, level: 1);
      await game.fetchTranslationQuestion(a, 1, en);
      await game.fetchTranslationQuestion(a, 1, en);
      expect(tracked.reads[resource], 1);
      expect(
        (await game.getQuestionBankAvailability(
          gameName: 'Mario Translation',
          level: 1,
        )).canPlay,
        isTrue,
      );
      final mario = await game.fetchMarioTranslationQuestion(a, 1);
      expect(mario.options, hasLength(3));
      expect(mario.options, contains(mario.correctAnswer));
      expect(tracked.reads[resource], 1);
      final japanese = await game.fetchTranslationQuestion(a, 1, jp);
      expect(japanese.options, everyElement(startsWith('Japanese')));
      expect(tracked.reads[resource], 2);
      await game.fetchWordSearchQuestion(a, 1);
      await game.fetchWordSearchQuestion(a, 1);
      expect(tracked.reads[resource], 3);
      await save('jp0', '日翻中', 'Japanese replaced');
      expect(
        (await game.fetchTranslationQuestion(a, 1, jp)).options,
        contains('Japanese replaced'),
      );
      expect(tracked.reads[resource], 4);
      await game.fetchTranslationQuestion(a, 1, jp);
      expect(tracked.reads[resource], 4);
      access.lock();
      await expectLater(game.fetchWordSearchQuestion(a, 1), throwsStateError);
    },
  );

  for (final kind in [OfflineRecordKind.accounting, OfflineRecordKind.points]) {
    test('$kind overview edit retries only its original window', () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final profile = access.active!;
      final records = ControllerOfflineRecords(access, profile, store: store);
      addTearDown(records.dispose);
      bool current() => identical(access.active, profile);
      final pages = ControllerLedgerPagination<OfflineLedgerPageRow>(
        canRead: current,
        accessChanges: access,
      );
      addTearDown(pages.dispose);
      await records.save(kind, {
        'account': 'Travel wallet',
        'category': 'personal',
        if (kind.needsCurrency) 'main_currency': 'USD',
      });
      const category = AccountCategory.personal;
      const search = 'travel';
      var reads = 0;
      var failNext = false;
      await pages.start((offset) async {
        reads++;
        if (failNext) {
          failNext = false;
          throw StateError('Overview unavailable');
        }
        return records.readWorkspaceLedgerPage(
          kind,
          offset: offset,
          accountCategory: category,
          filter: const LedgerExplorerFilter(keyword: search),
        );
      }, scope: (category, search));
      final original = pages.page!.rows.single.source;
      final viewport = pages.viewportRevision;
      failNext = true;
      final saved = await records.saveLedgerOverviewAccount(
        kind,
        id: original['id'] as String,
        name: 'Travel team',
        category: AccountCategory.project,
        visibleCategory: () => category,
        keyword: () => search,
        isCurrent: current,
        pages: pages,
      );
      final issues = (await saved.issues)!;
      expect(saved.outsideFilter, isTrue);
      expect(pages.page!.rows, isEmpty);
      expect(identical(viewport, pages.viewportRevision), isTrue);
      expect(await issues.single.retry!(), isTrue);
      expect(reads, 3);
      expect(pages.page!.rows, isEmpty);
      final project = await _readWorkspaceRows(
        records,
        kind,
        accountCategory: AccountCategory.project,
      );
      expect(project.single['account'], 'Travel team');
      if (kind.needsCurrency) expect(project.single['main_currency'], 'USD');
    });

    test('$kind rejects racing offline and signed-in local creates', () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final results = await Future.wait(
        [
          store.putNewLedgerAccount(
            owner: a,
            resource: kind.resource,
            id: 'first',
            data: {
              'id': 'first',
              'account': ' Wallet ',
              'category': 'personal',
              'is_valid': true,
            },
          ),
          records.save(kind, {'account': 'wallet', 'category': 'personal'}),
        ].map((write) async {
          try {
            await write;
            return true;
          } on DuplicateLedgerAccountName {
            return false;
          }
        }),
      );
      expect(results.where((created) => created), hasLength(1));
      await records.save(kind, {'account': 'wallet', 'category': 'project'});
      expect(await _readWorkspaceRows(records, kind), hasLength(2));
    });

    test(
      '$kind edits only its own account without overwriting history',
      () async {
        const id = 'editable';
        const other = 'other';
        for (final row in [
          (a, id, 'Old'),
          (a, other, 'Taken'),
          (b, id, 'Other'),
        ]) {
          await store.putNewLedgerAccount(
            owner: row.$1,
            resource: kind.resource,
            id: row.$2,
            data: {
              'id': row.$2,
              'account': row.$3,
              'category': 'personal',
              'is_valid': true,
              'created_by': row.$1,
              if (kind == OfflineRecordKind.accounting)
                'balance': 123
              else
                'points': 123,
            },
          );
        }
        Future<void> edit(String name, AccountCategory category) =>
            store.updateLedgerAccountIdentity(
              owner: a,
              resource: kind.resource,
              id: id,
              name: name,
              category: category,
              assertCurrent: () {},
            );
        await expectLater(
          edit(' taken ', AccountCategory.personal),
          throwsA(isA<DuplicateLedgerAccountName>()),
        );
        await edit(' Taken ', AccountCategory.project);
        final row = await store.readOnlyRow(
          owner: a,
          resource: kind.resource,
          id: id,
        );
        expect(row?['account'], 'Taken');
        expect(row?['category'], 'project');
        expect(
          row?[kind == OfflineRecordKind.accounting ? 'balance' : 'points'],
          123,
        );
        expect(
          (await store.readOnlyRow(
            owner: b,
            resource: kind.resource,
            id: id,
          ))?['account'],
          'Other',
        );
      },
    );

    test(
      '$kind accepts offline entries for legacy active accounts only',
      () async {
        const parent = 'legacy-ledger';
        const unavailable = 'archived-ledger';
        await store.put(
          owner: a,
          resource: kind.resource,
          id: parent,
          data: {'id': parent, 'account': 'Legacy'},
        );
        await store.put(
          owner: a,
          resource: kind.resource,
          id: unavailable,
          data: {'id': unavailable, 'account': 'Archived', 'is_valid': 'false'},
        );
        await enroll(a, aPin);
        expect(await access.unlock(a, aPin), isTrue);
        final records = ControllerOfflineRecords(
          access,
          access.active!,
          store: store,
        );
        expect(await records.readHomeLedgerAccount(kind, unavailable), isNull);
        expect(
          (await records.readHomeLedgerAccount(kind, parent))?['id'],
          parent,
        );
        expect((await _readWorkspaceRows(records, kind)).single['id'], parent);
        expect(
          (await _readWorkspaceRows(
            records,
            kind,
            accountCategory: AccountCategory.personal,
          )).single['id'],
          parent,
        );
        expect(
          await _readWorkspaceRows(
            records,
            kind,
            accountCategory: AccountCategory.project,
          ),
          isEmpty,
        );
        await records.save(kind, {
          'account': 'New team',
          'category': AccountCategory.project.name,
        });
        final project = (await _readWorkspaceRows(
          records,
          kind,
          accountCategory: AccountCategory.project,
        )).single;
        expect(project['category'], 'project');
        await records.save(kind, {'account': 'Default account'});
        final personal = await _readWorkspaceRows(
          records,
          kind,
          accountCategory: AccountCategory.personal,
        );
        expect(personal.map((row) => row['category']), contains('personal'));
        final data = {
          'description': 'Offline entry',
          'date': '2026-12-01T00:00:00Z',
          'value': 35,
          if (kind == OfflineRecordKind.accounting) 'currency': 'TWD',
        };
        await records.save(kind.child!, data, parentId: parent);
        await records.save(kind.child!, {
          ...data,
          'date': '2026-12-02T00:00:00Z',
          'primary_category': 'reserved',
          'value': -10,
        }, parentId: parent);
        expect(records.ledgerStatisticsRevision(kind, parent), 2);
        expect(
          records.ledgerStatisticsRevision(kind, project['id'] as String),
          0,
        );
        final draft = await records.ledgerEntryDraft(
          kind.child!,
          accountId: parent,
        );
        expect(draft?['value'], 35);
        final entry = (await _readWorkspaceRows(
          records,
          kind.child!,
          parentId: parent,
        )).firstWhere((row) => row['value'] == 35);
        final id = entry['id'] as String;
        expect(
          await records.ledgerEntryDraft(
            kind.child!,
            accountId: parent,
            id: id,
            visibleRow: entry,
          ),
          same(entry),
        );
        final incomplete = {...entry}..remove('description');
        final detail = await records.ledgerEntryDraft(
          kind.child!,
          accountId: parent,
          id: id,
          visibleRow: incomplete,
        );
        expect(detail?['description'], 'Offline entry');
        await expectLater(
          records.ledgerEntryDraft(
            kind.child!,
            accountId: project['id'] as String,
            id: id,
            visibleRow: entry,
          ),
          throwsStateError,
        );
        final editedTime = DateTime.utc(2026, 12, 3, 4, 10);
        final fields = kind == OfflineRecordKind.accounting
            ? ModelOfflineLedgerEntry.accountingFields(
                ModelOfflineLedgerEntry.accounting(
                  detail,
                  now: editedTime,
                ).copyWith(date: editedTime, secondaryCategory: 'Trip'),
              )
            : ModelOfflineLedgerEntry.pointsFields(
                ModelOfflineLedgerEntry.points(
                  detail,
                  now: editedTime,
                ).copyWith(date: editedTime, secondaryCategory: 'Trip'),
              );
        await records.save(kind.child!, fields, id: id, parentId: parent);
        expect(records.ledgerStatisticsRevision(kind, parent), 3);
        final saved = await records.readDetail(
          kind.child!,
          id,
          parentId: parent,
        );
        expect(saved['group'], 'Trip');
        expect(saved['date'], editedTime.toIso8601String());
        expect(
          (await _readWorkspaceRows(
            records,
            kind.child!,
            parentId: parent,
          )).singleWhere((row) => row['value'] == -10)['primary_category'],
          'reserved',
        );
        await expectLater(
          records.save(kind.child!, data, parentId: unavailable),
          throwsStateError,
        );
        await records.delete(kind.child!, id);
        expect(records.ledgerStatisticsRevision(kind, parent), 4);
        expect(
          records.ledgerStatisticsRevision(kind, project['id'] as String),
          0,
        );
        await expectLater(
          records.save(kind.child!, data, parentId: 'missing'),
          throwsStateError,
        );
      },
    );
  }

  test(
    'offline calendar reads overlapping events and edits only its own rows',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      const row = {
        'id': 'calendar-event',
        'name': 'Cross-month event',
        'start_date': '2026-11-29',
        'end_date': '2026-12-02',
        'master_graph_url': 'saved-local-image',
      };
      await records.saveCalendarEvent(
        EventItem.fromJson(json: row),
        isNew: true,
      );
      await store.put(
        owner: b,
        resource: OfflineRecordKind.calendar.resource,
        id: 'other-event',
        data: {...row, 'id': 'other-event'},
      );
      final events = await records.readCalendarWindow(
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 3),
      );
      expect(events.single.name, 'Cross-month event');
      await records.saveCalendarEvent(
        EventItem.fromJson(
          json: {...row, 'name': 'Renamed', 'master_graph_url': ''},
        ),
        isNew: false,
      );
      final saved = await records.readDetail(
        OfflineRecordKind.calendar,
        'calendar-event',
      );
      expect(saved['name'], 'Renamed');
      expect(saved['master_graph_url'], 'saved-local-image');
      await records.save(OfflineRecordKind.calendar, {
        'is_completed': true,
      }, id: 'calendar-event');
      expect(
        (await records.readCalendarWindow(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 3),
        )).single.isCompleted,
        isTrue,
      );
      access.lock();
      await expectLater(
        records.readCalendarWindow(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 3),
        ),
        throwsStateError,
      );
    },
  );

  test(
    'offline home and ledger search use only the unlocked account',
    () async {
      final day = DateTime(2026, 12, 2, 12);
      final aAccount = OfflineRecordKind.accounting.resource;
      final aEntry = OfflineRecordKind.accountingEntry.resource;
      await store.put(
        owner: a,
        resource: aAccount,
        id: 'wallet',
        data: {
          'id': 'wallet',
          'account': 'Daily Wallet',
          'main_currency': 'TWD',
          'is_valid': true,
        },
      );
      for (final (owner, id, amount) in [
        (a, 'positive', 500),
        (a, 'negative', -100),
        (b, 'private', 999),
      ]) {
        await store.put(
          owner: owner,
          resource: aEntry,
          id: id,
          data: {
            'id': id,
            'account_id': 'wallet',
            'date': day.toUtc().toIso8601String(),
            'currency': 'TWD',
            'description': 'Payments',
            'group': 'Transit',
            'value': amount,
          },
        );
      }
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(access, access.active!);
      final dashboard = ControllerOfflineHome.forRecords(
        records,
        now: () => day,
      );
      addTearDown(dashboard.dispose);
      await dashboard.refreshAll();
      const accountingSection = OfflineHomeSection.accounting;
      final home = dashboard.todayOverview;
      expect(dashboard.ledgerCard(accountingSection).accountId, 'wallet');
      expect(home.accounting.total, 400);
      expect(
        await records.explicitHomeLedgerId(OfflineRecordKind.accounting),
        isNull,
      );
      await records.selectHomeLedger(OfflineRecordKind.accounting, null);
      await dashboard.refresh(OfflineHomeSection.accounting);
      final cleared = dashboard.todayOverview;
      expect(dashboard.ledgerCard(accountingSection).accountId, isNull);
      expect(cleared.accounting.ready, isTrue);
      expect(identical(cleared.events, home.events), isTrue);
      expect(cleared.points, home.points);
      await records.selectHomeLedger(OfflineRecordKind.accounting, 'wallet');
      expect(
        await records.explicitHomeLedgerId(OfflineRecordKind.accounting),
        'wallet',
      );
      await dashboard.refresh(OfflineHomeSection.accounting);
      expect(dashboard.ledgerCard(accountingSection).today, 400);
      expect(
        await _readWorkspaceRows(
          records,
          OfflineRecordKind.accounting,
          ledgerSearch: '  WALLET ',
        ),
        hasLength(1),
      );
      expect(
        (await _readWorkspaceRows(
          records,
          OfflineRecordKind.accountingEntry,
          parentId: 'wallet',
          ledgerSearch: 'transit',
          positiveEntry: false,
        )).single['id'],
        'negative',
      );
      access.lock();
      await dashboard.refreshAll();
      expect(dashboard.ledgerCard(accountingSection).summaryRevision, isNull);
    },
  );

  test(
    'logged-in device completion claims an unfinished event only once',
    () async {
      Future<CalendarCompletionStatus> complete(String id) =>
          store.completeCalendarOnce(owner: a, id: id, assertCurrent: () {});
      expect(await complete('missing'), CalendarCompletionStatus.notFound);
      await store.put(
        owner: a,
        resource: OfflineRecordKind.calendar.resource,
        id: 'event-once',
        data: {'id': 'event-once', 'name': 'Event', 'is_completed': false},
      );
      final results = await Future.wait([
        complete('event-once'),
        complete('event-once'),
      ]);
      expect(
        results,
        unorderedEquals([
          CalendarCompletionStatus.completedNow,
          CalendarCompletionStatus.alreadyCompleted,
        ]),
      );
    },
  );

  test(
    'offline calendar completion rolls back and does not duplicate writes',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final records = ControllerOfflineRecords(access, access.active!);
      final day = DateTime(2026, 12, 2, 12);
      await records.saveCalendarEvent(
        EventItem.fromJson(
          json: {
            'id': 'calendar-transaction',
            'name': 'Trip',
            'start_date': '2026-12-02',
            'repeat_options': 'every_day',
          },
        ),
        isNew: true,
      );
      Future<ModelEventCompletionResult> complete(
        String account, {
        bool Function()? canWrite,
      }) => records.completeWithRecords(
        id: 'calendar-transaction',
        recordedAt: day,
        addToMemory: true,
        accountingId: account,
        expense: 100,
        canWriteLinkedRecords: canWrite,
      );
      await expectLater(complete('missing'), throwsStateError);
      expect(
        await records.calendarMemoryIds({'calendar-transaction'}),
        isEmpty,
      );
      expect(
        (await records.readDetail(
          OfflineRecordKind.calendar,
          'calendar-transaction',
        ))['is_completed'],
        isFalse,
      );
      await store.put(
        owner: a,
        resource: OfflineRecordKind.accounting.resource,
        id: 'wallet',
        data: {'id': 'wallet', 'account': 'Wallet', 'is_valid': true},
      );
      var scopeChecks = 0;
      await expectLater(
        complete('wallet', canWrite: () => ++scopeChecks < 4),
        throwsStateError,
      );
      expect(
        await records.calendarMemoryIds({'calendar-transaction'}),
        isEmpty,
      );
      expect(
        await _readWorkspaceRows(
          records,
          OfflineRecordKind.accountingEntry,
          parentId: 'wallet',
        ),
        isEmpty,
      );
      final result = await complete('wallet');
      expect(result.memorySaved, isTrue);
      expect(result.expenseSaved, isTrue);
      expect(result.incomeSaved, isFalse);
      expect(result.pointsSaved, isFalse);
      expect(await records.calendarMemoryIds({'calendar-transaction'}), {
        'calendar-transaction',
      });
      final defaults = await records.completionLedgerDefaults(
        accountingId: 'wallet',
      );
      expect(defaults.accounting, (false, 'uncategorized'));
      expect(defaults.points, isNull);
      final alreadyCompleted = await complete('wallet');
      expect(
        alreadyCompleted.skippedStatus,
        CalendarCompletionStatus.alreadyCompleted,
      );
      final rows = await _readWorkspaceRows(
        records,
        OfflineRecordKind.accountingEntry,
        parentId: 'wallet',
      );
      expect(rows.single['value'], -100);
      expect(
        (await records.linkedLedger(
          OfflineRecordKind.accounting,
          'calendar-transaction',
        ))?.id,
        'wallet',
      );
      expect(
        await records.linkedLedger(
          OfflineRecordKind.accounting,
          'another-event',
        ),
        isNull,
      );
      final next = await records.generateDueCalendarRepeats(day);
      expect(next.single.next.startDate, DateTime(2026, 12, 3));
      expect(next.single.next.isCompleted, isFalse);
      expect(await records.generateDueCalendarRepeats(day), isEmpty);
      await records.saveCalendarEvent(
        EventItem.fromJson(
          json: {
            'id': 'repeat-after-first-check',
            'name': 'Added after checking',
            'start_date': '2026-12-02',
            'repeat_options': 'every_day',
          },
        ),
        isNew: true,
      );
      expect(
        (await records.generateDueCalendarRepeats(day)).single.next.name,
        'Added after checking',
      );
      final profile = access.active!;
      final repository = RepositoryLocalPersonalExportRows(store);
      Future<List<Map<String, dynamic>>> exportRows(
        Iterable<String> resources,
      ) => repository.read(
        owner: profile.account,
        resources: resources.where(profile.allowsResource),
        confirmAccess: () => access.confirmActive(profile),
        requireResource: profile.requireResource,
      );
      final exported = await exportRows(RepositoryPersonalExportRows.tables);
      final memories = await exportRows([OfflineRecordKind.memories.resource]);
      expect(memories, isNotEmpty);
      expect(
        memories.map((item) => item['table_name']),
        everyElement('memory_trace'),
      );
      expect(
        exported.map((item) => item['table_name']),
        contains('accounting_detail'),
      );
    },
  );

  test(
    'question management reads and writes only the unlocked device account',
    () async {
      await enroll(a, aPin);
      expect(await access.unlock(a, aPin), isTrue);
      final service = ServiceGame.offlineQuestions(access, access.active!);
      const game = 'Translation (CH-EN)';
      await service.addTranslationQuestion(
        question: 'Hello',
        answer: '你好',
        group: '英翻中',
        level: 1,
      );
      final page = await service.fetchMyQuestionManagementPage(gameName: game);
      final question = page.page.questions.single;
      expect(page.groups, ['英翻中']);
      await service.setMyQuestionActive(
        gameName: game,
        questionId: question.id,
        isActive: false,
      );
      expect(
        (await service.fetchMyQuestions(
          gameName: game,
          status: 'active',
        )).questions,
        isEmpty,
      );
      await service.addSocialQuestion(
        title: 'Greeting',
        scene: 'Meet a classmate',
        category: 'social',
        level: 1,
        choices: [
          for (var index = 0; index < 3; index++)
            {
              'option_text': 'Choice $index',
              'score': index == 0 ? 10 : 0,
              'is_best': index == 0,
              if (index == 1) 'feedback': 'Listen first',
            },
        ],
      );
      expect(
        (await service.fetchMySocialQuestionManagementPage())
            .page
            .questions
            .single
            .title,
        'Greeting',
      );
      final gameService = ServiceOfflineGame(
        access,
        access.active!,
        store: store,
      );
      expect(
        (await gameService.getQuestionBankAvailability(
          gameName: 'Social',
          level: 1,
        )).canPlay,
        isTrue,
      );
      final scenario = await gameService.fetchSocialQuestion(a, 1);
      expect(scenario.explanationFor('Choice 1'), 'Listen first');
      expect(scenario.explanationFor('Choice 0'), isNull);
      await gameService.submitSocialAnswer(
        userName: a,
        questionId: scenario.id,
        answer: scenario.correctAnswer,
        isRightAnswer: true,
      );
      expect(
        (await store.readOnlyRows(
          owner: a,
          resource: 'game_social_user',
        )).single['question_id'],
        scenario.id,
      );
      await service.setMySocialQuestionActive(id: scenario.id, isActive: false);
      expect(
        (await gameService.getQuestionBankAvailability(
          gameName: 'Social',
          level: 1,
        )).canPlay,
        isFalse,
      );
      access.lock();
      await expectLater(
        service.deleteMyQuestion(gameName: game, questionId: question.id),
        throwsStateError,
      );
    },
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
          (await _readWorkspaceRows(
                alice,
                OfflineRecordKind.accounting,
              )).single['id']
              as String;
      await alice.save(OfflineRecordKind.accountingEntry, {
        'description': 'Cash',
        'date': '2026-12-01T00:00:00Z',
        'value': 35,
        'currency': 'TWD',
      }, parentId: wallet);
      expect(
        (await _readWorkspaceRows(
          alice,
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
      expect(
        await bob.readCalendarWindow(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 31),
        ),
        isEmpty,
      );
      await expectLater(
        alice.readCalendarWindow(DateTime(2026, 12, 1), DateTime(2026, 12, 31)),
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
      final fullDescription = List.filled(100, 'Private note ').join();
      final descriptionPreview = fullDescription.substring(0, 240);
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
              'description': fullDescription,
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
      final first = (await controller.readMemoryPage(
        emptyMemorySearch(),
        includeCounts: true,
        offset: 0,
        limit: 41,
      )).rows;
      final next = (await controller.readMemoryPage(
        emptyMemorySearch(),
        includeCounts: true,
        offset: 40,
        limit: 41,
      )).rows;
      expect(first, hasLength(41));
      expect(next, hasLength(26));
      expect(first.first, {
        'id': '000',
        'name': 'Legacy 000',
        'start_date': '2026-12-01',
        'description': descriptionPreview,
        'offline_image_omitted': true,
      });
      expect(next.last['id'], '065');
      final detail = await controller.readDetail(
        OfflineRecordKind.memories,
        '000',
      );
      expect(detail['master_graph_url'], largeImage);
      expect(detail['description'], fullDescription);
      expect(detail['sub_events'], [
        {'name': 'Child'},
      ]);
      final exporter = _MemoryWorkbookExporter();
      final export = ControllerOfflineExport(access, access.active!);
      addTearDown(export.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      final result = await export.export(
        exporter: exporter,
        loc: loc,
        memoriesOnly: true,
      );
      expect(result.status, FileExportStatus.success);
      final sheet = Excel.decodeBytes(exporter.bytes!).tables['Sheet1']!;
      expect(
        sheet.rows.first.first!.value.toString(),
        loc.excelColumnHeaderActivityName,
      );
      expect(sheet.rows[1].first!.value.toString(), 'Legacy 000');
      expect(sheet.rows[2].first!.value.toString(), '  └ Child');
      expect(
        sheet.rows[1].map((cell) => cell?.value.toString()),
        contains(fullDescription),
      );
      expect(
        sheet.rows[1].map((cell) => cell?.value.toString()),
        isNot(contains(largeImage)),
      );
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
        (await controller.readMemoryPage(
          emptyMemorySearch(),
          includeCounts: true,
          offset: 0,
          limit: 41,
        )).rows.any(
          (row) =>
              row['id'] == '000' &&
              row['name'] == 'Edited' &&
              row['description'] == descriptionPreview,
        ),
        isTrue,
      );
      await controller.delete(OfflineRecordKind.memories, '000');
      expect(
        (await controller.readMemoryPage(
          emptyMemorySearch(),
          includeCounts: true,
          offset: 0,
          limit: 41,
        )).rows.any((row) => row['id'] == '000'),
        isFalse,
      );
      await store.deleteAllRecords(owner: a);
      expect(
        (await controller.readMemoryPage(
          emptyMemorySearch(),
          includeCounts: true,
          offset: 0,
          limit: 41,
        )).rows,
        isEmpty,
      );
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

class _LedgerDraftReadStore extends LocalDataStore {
  _LedgerDraftReadStore(super.database) : super.withDatabase();
  int reads = 0;

  @override
  Future<List<Map<String, dynamic>>> ledgerScopeRows({
    required String owner,
    required String resource,
    required String accountId,
    required String type,
  }) {
    reads++;
    return super.ledgerScopeRows(
      owner: owner,
      resource: resource,
      accountId: accountId,
      type: type,
    );
  }
}

class _MemoryReadStore extends LocalDataStore {
  _MemoryReadStore(super.database) : super.withDatabase();

  bool failNext = false;
  int reads = 0;
  Future<void> Function()? afterRead;

  @override
  Future<OfflineMemoryPage> readOfflineMemoryPage({
    required OfflineProfile profile,
    required ModelOfflineMemorySearch search,
    required int offset,
    required bool includeCounts,
    String? city,
    Set<String>? cities,
    required int limit,
  }) async {
    reads++;
    if (failNext) {
      failNext = false;
      throw StateError('memory_read_failed');
    }
    final page = await super.readOfflineMemoryPage(
      profile: profile,
      search: search,
      offset: offset,
      includeCounts: includeCounts,
      city: city,
      cities: cities,
      limit: limit,
    );
    final pause = afterRead;
    afterRead = null;
    if (pause != null) await pause();
    return page;
  }
}

class _QuestionReadStore extends LocalDataStore {
  _QuestionReadStore(super.database) : super.withDatabase();

  final reads = <String, int>{};

  @override
  Future<List<Map<String, dynamic>>> readOnlyMatchingRows({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    Object? cacheScope,
  }) {
    reads.update(resource, (count) => count + 1, ifAbsent: () => 1);
    return super.readOnlyMatchingRows(
      owner: owner,
      resource: resource,
      matches: matches,
      cacheScope: cacheScope,
    );
  }
}
