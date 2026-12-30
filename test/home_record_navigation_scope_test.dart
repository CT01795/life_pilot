import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/accounting/service_ledger_entry_defaults.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_record_navigation.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/page_point_record_detail.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';

class _Auth extends ControllerAuth {
  String? owner = 'a@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;
  int revision = 0;
  @override
  String? get currentAccount => owner;
  @override
  DataStorageLocation get preferredStorage => storage;
  @override
  int get personalDataRevision => revision;

  void publishScopeChange() => notifyListeners();
}

class _Accounting extends ServiceAccounting {
  final pending = Completer<List<ModelAccountingAccount>>();
  int idReads = 0;
  int listReads = 0;
  int writes = 0;
  @override
  Future<void> insertRecordsBatch({
    required String accountId,
    required String type,
    required List<AccountingPreview> records,
    required String? currency,
  }) async {
    expect(accountId, 'selected');
    expect(type, 'balance');
    expect(records.single.description, 'Quick record');
    expect(records.single.value, 10);
    expect(records.single.primaryCategory, 'other_income');
    writes++;
  }

  @override
  Future<ModelAccountingAccount?> fetchAccountById({
    required String user,
    required String accountId,
  }) async {
    idReads++;
    expect(user, 'a@example.com');
    expect(accountId, 'selected');
    return (await pending.future).where((a) => a.id == accountId).firstOrNull;
  }

  @override
  Future<List<ModelAccountingAccount>> fetchAccounts({
    required String user,
    String? category,
    String? searchQuery,
    required int offset,
    required int limit,
  }) {
    listReads++;
    expect(user, 'a@example.com');
    return pending.future;
  }
}

class _Points extends ServicePointRecord {
  final pending = Completer<List<ModelPointRecordAccount>>();
  int idReads = 0;
  int listReads = 0;
  int writes = 0;
  @override
  Future<void> insertRecordsBatch({
    required String accountId,
    required String type,
    required List<PointRecordPreview> records,
  }) async {
    expect(accountId, 'selected');
    expect(type, 'points');
    expect(records.single.description, 'Quick record');
    expect(records.single.value, -10);
    expect(records.single.primaryCategory, 'uncategorized');
    writes++;
  }

  @override
  Future<ModelPointRecordAccount?> fetchAccountById({
    required String user,
    required String accountId,
  }) async {
    idReads++;
    expect(user, 'a@example.com');
    expect(accountId, 'selected');
    return (await pending.future).where((a) => a.id == accountId).firstOrNull;
  }

  @override
  Future<List<ModelPointRecordAccount>> fetchAccounts({
    required String user,
    String? category,
    String? searchQuery,
    required int offset,
    required int limit,
  }) {
    listReads++;
    expect(user, 'a@example.com');
    return pending.future;
  }
}

class _Dashboard extends ControllerDashboard {
  _Dashboard(ProviderLocale locale)
    : super(repository: DashboardRepository(), localeProvider: locale);
  int refreshed = 0;
  @override
  Future<void> refreshAccounting({required String accountId}) async {
    refreshed++;
  }

  @override
  Future<void> refreshPoints({required String accountId}) async {
    refreshed++;
  }
}

class _Defaults extends ServiceLedgerEntryDefaults {
  Completer<({(bool, String)? accounting, (bool, String)? points})>? pending;

  @override
  Future<({(bool, String)? accounting, (bool, String)? points})> load({
    required String expectedEmail,
    String? accountingAccountId,
    String? pointAccountId,
  }) async {
    expect(expectedEmail, 'a@example.com');
    expect(accountingAccountId ?? pointAccountId, 'selected');
    if (pending case final read?) return read.future;
    return (
      accounting: accountingAccountId == null ? null : (true, 'other_income'),
      points: pointAccountId == null ? null : (false, 'uncategorized'),
    );
  }
}

// Record route requests without building real detail pages or loading their DB.
class _RecordingNavigator extends Navigator {
  const _RecordingNavigator({
    required super.key,
    required super.onGenerateRoute,
  });
  @override
  NavigatorState createState() => _RecordingNavigatorState();
}

class _RecordingNavigatorState extends NavigatorState {
  final requested = <Route<dynamic>>[];
  final returned = Completer<void>();
  @override
  Future<T?> push<T extends Object?>(Route<T> route) {
    requested.add(route);
    return returned.future.then<T?>((_) => null);
  }
}

class _Fixture {
  _Fixture() {
    view = ModelAuthView(auth);
    dashboard = _Dashboard(locale);
    dashboard.setting
      ..accountingAccountId = 'selected'
      ..accountingAccountName = 'Selected'
      ..pointAccountId = 'selected'
      ..pointAccountName = 'Selected';
  }
  final auth = _Auth();
  final locale = ProviderLocale(locale: const Locale('en'));
  late final ModelAuthView view;
  late final _Dashboard dashboard;
  final accounting = _Accounting();
  final points = _Points();
  final defaults = _Defaults();
  final navigation = GlobalKey<_RecordingNavigatorState>();
  late BuildContext context;
  Future<void>? operation;

  Widget app({required bool isPoints, required bool quick}) {
    Widget home(BuildContext ctx) {
      context = ctx;
      return Scaffold(
        body: TextButton(
          onPressed: () {
            operation = isPoints
                ? (quick
                      ? openHomePointQuickAdd(ctx)
                      : openHomePointDetails(ctx))
                : (quick
                      ? openHomeAccountingQuickAdd(ctx)
                      : openHomeAccountingDetails(ctx));
            unawaited(operation);
          },
          child: const Text('Open'),
        ),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ModelAuthView>.value(value: view),
        ChangeNotifierProvider<ControllerDashboard>.value(value: dashboard),
        Provider<ServiceAccounting>.value(value: accounting),
        Provider<ServicePointRecord>.value(value: points),
        Provider<ServiceLedgerEntryDefaults>.value(value: defaults),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: quick
            ? Builder(builder: home)
            : _RecordingNavigator(
                key: navigation,
                onGenerateRoute: (_) => MaterialPageRoute<void>(builder: home),
              ),
      ),
    );
  }

  int get writes => accounting.writes + points.writes;

  void complete({bool empty = false}) {
    accounting.pending.complete(
      empty
          ? []
          : [
              ModelAccountingAccount(
                id: 'other',
                accountName: 'Other',
                category: 'personal',
              ),
              ModelAccountingAccount(
                id: 'selected',
                accountName: 'Selected',
                category: 'personal',
              ),
            ],
    );
    points.pending.complete(
      empty
          ? []
          : [
              ModelPointRecordAccount(
                id: 'other',
                accountName: 'Other',
                category: 'personal',
              ),
              ModelPointRecordAccount(
                id: 'selected',
                accountName: 'Selected',
                category: 'personal',
              ),
            ],
    );
  }

  void dispose() {
    view.dispose();
    auth.dispose();
    if (!dashboard.notifierDisposed) dashboard.dispose();
    locale.dispose();
  }
}

void main() {
  for (final points in [false, true]) {
    testWidgets(
      'home details ignore repeat opens until return (points=$points)',
      (tester) async {
        final f = _Fixture();
        addTearDown(f.dispose);
        await tester.pumpWidget(f.app(isPoints: points, quick: false));
        await tester.pumpAndSettle();
        final open = points ? openHomePointDetails : openHomeAccountingDetails;
        await tester.tap(find.text('Open'));
        final first = f.operation!;
        await open(f.context);
        expect(f.accounting.idReads + f.points.idReads, 1);
        f.complete();
        await tester.pumpAndSettle();
        final navigator = f.navigation.currentState!;
        await open(f.context);
        expect(navigator.requested, hasLength(1));
        expect(f.accounting.idReads + f.points.idReads, 1);
        navigator.returned.complete();
        await first;

        await open(f.context);
        expect(navigator.requested, hasLength(2));
        expect(f.accounting.idReads + f.points.idReads, 2);
      },
    );

    testWidgets(
      'home details wait for a preferred account switch (points=$points)',
      (tester) async {
        final f = _Fixture();
        addTearDown(f.dispose);
        await tester.pumpWidget(f.app(isPoints: points, quick: false));
        await tester.pumpAndSettle();
        final gate = Completer<void>();
        final change = f.dashboard.changeHomeLedgerSelection(
          points: points,
          save: () => gate.future,
        );
        await tester.tap(find.text('Open'));
        await f.operation;
        expect(f.accounting.idReads + f.points.idReads, 0);
        expect(f.navigation.currentState!.requested, isEmpty);
        gate.complete();
        await change;

        await tester.tap(find.text('Open'));
        expect(f.accounting.idReads + f.points.idReads, 1);
        f.complete();
        await tester.pumpAndSettle();
        expect(f.navigation.currentState!.requested, hasLength(1));
        f.navigation.currentState!.returned.complete();
        await f.operation;
      },
    );
  }

  testWidgets('home buttons share a single quick entry through cancellation', (
    tester,
  ) async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await tester.pumpWidget(f.app(isPoints: false, quick: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    final first = f.operation!;
    await openHomeAccountingQuickAdd(f.context);
    await openHomePointQuickAdd(f.context);
    expect(f.accounting.idReads, 1);
    expect(f.points.idReads, 0);
    f.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await openHomePointQuickAdd(f.context);
    expect(f.points.idReads, 0);
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    await first;
    await tester.tap(find.text('Open'));
    final next = f.operation!;
    await tester.pump();
    await tester.pumpAndSettle();
    expect(f.accounting.idReads, 2);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    await next;
    expect(f.writes, 0);
    await tester.pumpWidget(const SizedBox());
  });

  for (final isPoints in [false, true]) {
    for (final stale in [false, true]) {
      testWidgets(
        '$isPoints: failing defaults continue only for an active account (stale: $stale)',
        (tester) async {
          final f = _Fixture();
          addTearDown(f.dispose);
          final defaults = f.defaults.pending = Completer();
          await tester.pumpWidget(f.app(isPoints: isPoints, quick: true));
          await tester.tap(find.text('Open'));
          f.complete();
          await tester.pump();
          defaults.completeError(
            stale
                ? const ManualEntryDefaultsScopeChanged()
                : StateError('Defaults unavailable'),
          );
          await tester.pumpAndSettle();
          final loc = lookupAppLocalizations(const Locale('en'));
          expect(
            find.byType(AlertDialog),
            stale ? findsNothing : findsOneWidget,
          );
          if (!stale) {
            await _fillQuickRecord(tester);
            await tester.tap(find.text(loc.cancel));
            await tester.pumpAndSettle();
            expect(find.text(loc.eventDraftLeaveTitle), findsOneWidget);
            await tester.tap(find.text(loc.eventDraftDiscard));
            await tester.pumpAndSettle();
          }
          expect(find.byType(AlertDialog), findsNothing);
          await f.operation;
          expect(f.writes, 0);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
    for (final quick in [false, true]) {
      for (final change in [
        'owner',
        'storage',
        'revision',
        'selection',
        'disposed',
        'unmounted',
      ]) {
        testWidgets(
          '$isPoints/$quick: $change discards a late account result',
          (tester) async {
            final f = _Fixture();
            addTearDown(f.dispose);
            await tester.pumpWidget(f.app(isPoints: isPoints, quick: quick));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Open'));
            final navigator = f.navigation.currentState;
            switch (change) {
              case 'owner':
                f.auth.owner = 'b@example.com';
              case 'storage':
                f.auth.storage = DataStorageLocation.local;
              case 'revision':
                f.auth.revision++;
              case 'selection':
                f.dashboard.setting.accountingAccountId = 'changed';
                f.dashboard.setting.pointAccountId = 'changed';
              case 'disposed':
                f.dashboard.dispose();
              case 'unmounted':
                await tester.pumpWidget(const SizedBox());
            }
            f.complete();
            await tester.pump();
            await f.operation;
            expect(navigator?.requested ?? [], isEmpty);
            expect(find.byType(AlertDialog), findsNothing);
            expect(f.dashboard.refreshed, 0);
            expect(tester.takeException(), null);
            await tester.pumpWidget(const SizedBox());
          },
        );
      }

      testWidgets('$isPoints/$quick: missing account never opens a detail', (
        tester,
      ) async {
        final f = _Fixture();
        addTearDown(f.dispose);
        await tester.pumpWidget(f.app(isPoints: isPoints, quick: quick));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        f.complete(empty: true);
        await tester.pump();
        await f.operation;
        expect(f.navigation.currentState?.requested ?? [], isEmpty);
        expect(find.byType(AlertDialog), findsNothing);
        final loc = lookupAppLocalizations(const Locale('en'));
        expect(find.text(loc.ledgerQuickAccountMissing), findsOneWidget);
        expect(f.dashboard.refreshed, 0);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets(
        '$isPoints/$quick: unchanged scope opens the selected destination',
        (tester) async {
          final f = _Fixture();
          addTearDown(f.dispose);
          await tester.pumpWidget(f.app(isPoints: isPoints, quick: quick));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Open'));
          f.complete();
          await tester.pumpAndSettle();
          if (quick) {
            expect(find.byType(AlertDialog), findsOneWidget);
            expect(find.byType(PageAccountingDetail), findsNothing);
            expect(find.byType(PagePointRecordDetail), findsNothing);
            await _fillQuickRecord(tester);
            await tester.tap(
              find.text(lookupAppLocalizations(const Locale('en')).save),
            );
            await tester.pumpAndSettle();
            await f.operation;
            expect(f.writes, 1);
            expect(f.dashboard.refreshed, 1);
            expect(find.byType(AlertDialog), findsNothing);
            expect(f.points.listReads + f.accounting.listReads, 0);
            return;
          }
          final navigator = f.navigation.currentState!;
          final route = navigator.requested.single as MaterialPageRoute<void>;
          final page = route.builder(f.context);
          if (isPoints) {
            expect((page as PagePointRecordDetail).account.id, 'selected');
            expect(f.points.idReads, 1);
            expect(f.points.listReads, 0);
          } else {
            expect((page as PageAccountingDetail).account.id, 'selected');
            expect(f.accounting.idReads, 1);
            expect(f.accounting.listReads, 0);
          }
          navigator.returned.complete();
          await tester.pump();
          await f.operation;
          expect(f.dashboard.refreshed, 0);
          route.dispose();
          await tester.pumpWidget(const SizedBox());
        },
      );
    }

    for (final scopeChanged in [false, true]) {
      testWidgets(
        '$isPoints: a changed detail refreshes only its current home account (scope changed: $scopeChanged)',
        (tester) async {
          final f = _Fixture();
          addTearDown(f.dispose);
          await tester.pumpWidget(f.app(isPoints: isPoints, quick: false));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Open'));
          f.complete();
          await tester.pumpAndSettle();
          final navigator = f.navigation.currentState!;
          final route = navigator.requested.single as MaterialPageRoute<void>;
          final page = route.builder(f.context);
          if (page is PagePointRecordDetail) {
            page.onRecordsChanged!();
          } else {
            (page as PageAccountingDetail).onRecordsChanged!();
          }
          if (scopeChanged) f.auth.revision++;
          navigator.returned.complete(); // System back doesn't send a value.
          await tester.pump();
          await f.operation;
          expect(f.dashboard.refreshed, scopeChanged ? 0 : 1);
          route.dispose();
          await tester.pumpWidget(const SizedBox());
        },
      );
    }

    testWidgets(
      '$isPoints: saving after scope change cannot refresh old account',
      (tester) async {
        final f = _Fixture();
        addTearDown(f.dispose);
        await tester.pumpWidget(f.app(isPoints: isPoints, quick: true));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        f.complete();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await _fillQuickRecord(tester);
        f.auth.revision++;
        final loc = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(loc.save));
        await tester.pumpAndSettle();
        expect(f.writes, 0);
        expect(find.byType(AlertDialog), findsOneWidget);
        // Publish the scope change as the real auth controller does. The
        // stale editor should close without asking to discard its draft.
        f.auth.publishScopeChange();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        await f.operation;
        expect(f.dashboard.refreshed, 0);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

Future<void> _fillQuickRecord(WidgetTester tester) async {
  final loc = lookupAppLocalizations(const Locale('en'));
  Finder field(String label) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  );
  await tester.enterText(field(loc.description), 'Quick record');
  await tester.enterText(field(loc.recordValue), '10');
  await tester.ensureVisible(find.text(loc.save));
}
