import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/accounting/accounting_account_navigation.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/apps/service_module.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/model_accounting_detail.dart';
import 'package:life_pilot/accounting/repository_ledger_account_identity.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/point_record/controller_point_record_list.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/model_point_record_detail.dart';
import 'package:life_pilot/point_record/page_point_record_detail.dart';
import 'package:life_pilot/point_record/point_record_account_navigation.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';

class _Auth extends ControllerAuth {
  String account = 'a@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;
  @override
  String get currentAccount => account;
  @override
  DataStorageLocation get preferredStorage => storage;
  @override
  bool get isSysAdmin => false;
  @override
  bool get accountVerificationBlocked => false;
  void switchAccount() {
    account = 'b@example.com';
    notifyListeners();
  }

  void switchStorage() {
    storage = DataStorageLocation.local;
    notifyListeners();
  }
}

class _PointsGrant extends ServiceModule {
  bool granted = true;

  @override
  Future<List<String>> loadModulesFromServer(
    String account, {
    bool force = false,
  }) async => granted ? ['pointsRecord'] : [];
}

class _Requests {
  Completer<ModelAccountingAccount?>? accountingLookup;
  ModelPointRecordAccount? linkedPoints;
  int creates = 0;
  final createdDrafts = <(String, String, String?)>[];
  final refreshed = <String>[];
  final categories = <String>[];
  final searches = <String?>[];
  final pending = <Completer<List<String>>>[];
  bool immediate = false;
  List<String>? allRows;
  void Function()? onFetch;
  int deletes = 0;
  bool deleteFails = false;
  bool createFails = false;
  Completer<void>? createGate;
  Future<List<String>> fetch(
    String? category, {
    String? searchQuery,
    int? offset,
    int? limit,
  }) {
    categories.add(category!);
    searches.add(searchQuery);
    onFetch?.call();
    if (allRows case final rows?) {
      final start = offset ?? 0;
      return Future.value(rows.skip(start).take(limit ?? rows.length).toList());
    }
    if (immediate) return Future.value(['$category account']);
    final request = Completer<List<String>>();
    pending.add(request);
    return request.future;
  }
}

class _PendingAccountImage extends XFile {
  _PendingAccountImage() : super.fromData(Uint8List(0));
  final bytes = Completer<Uint8List>();

  @override
  Future<Uint8List> readAsBytes() => bytes.future;
}

class _Accounting extends ServiceAccounting {
  _Accounting(this.requests);
  final uploadedImages = <String>[];

  @override
  Future<Uint8List> uploadAccountImageBytesDirect(
    String accountId,
    Uint8List imageBytes, {
    bool Function()? isTargetCurrent,
  }) async {
    if (isTargetCurrent?.call() != false) uploadedImages.add(accountId);
    return imageBytes;
  }

  final _Requests requests;
  int creates = 0;
  @override
  Future<void> deleteAccount({required String accountId}) async {
    requests.deletes++;
    if (requests.deleteFails) throw StateError('delete rejected');
    requests.allRows!.remove(accountId);
  }

  @override
  Future<LedgerExplorerPage<ModelAccountingDetail>> fetchExplorerPage({
    required String accountId,
    required String type,
    required LedgerExplorerFilter filter,
    required int offset,
  }) async =>
      const LedgerExplorerPage(rows: [], nextOffset: null, accountTotal: 0);
  @override
  Future<ModelAccountingAccount?> fetchAccountById({
    required String user,
    required String accountId,
  }) async {
    requests.refreshed.add(accountId);
    return ModelAccountingAccount(
      id: accountId,
      accountName: accountId,
      category: 'personal',
      balance: 42,
    );
  }

  @override
  Future<List<ModelAccountingAccount>> fetchAccounts({
    required String user,
    String? category,
    String? searchQuery,
    required int offset,
    required int limit,
  }) async =>
      (await requests.fetch(
            category,
            searchQuery: searchQuery,
            offset: offset,
            limit: limit,
          ))
          .map(
            (id) => ModelAccountingAccount(
              id: id,
              accountName: id,
              category: category!,
              currency: 'TWD',
            ),
          )
          .toList();
  @override
  Future<ModelAccountingAccount?> findAccountByEventId({
    required String eventId,
    required String user,
  }) async => await requests.accountingLookup?.future;
  @override
  Future<ModelAccountingAccount> createAccount({
    required String name,
    required String user,
    required String? currency,
    required String category,
    String? eventId,
  }) async {
    creates++;
    requests.creates++;
    if (requests.createFails) throw StateError('create rejected');
    requests.createdDrafts.add((name, category, currency));
    if (requests.createGate case final gate?) await gate.future;
    return ModelAccountingAccount(
      id: 'new',
      accountName: name,
      category: category,
    );
  }
}

class _Points extends ServicePointRecord {
  _Points(this.requests);
  final _Requests requests;
  @override
  Future<void> deleteAccount({required String accountId}) async {
    requests.deletes++;
    if (requests.deleteFails) throw StateError('delete rejected');
    requests.allRows!.remove(accountId);
  }

  @override
  Future<LedgerExplorerPage<ModelPointRecordDetail>> fetchExplorerPage({
    required String accountId,
    required String type,
    required LedgerExplorerFilter filter,
    required int offset,
  }) async =>
      const LedgerExplorerPage(rows: [], nextOffset: null, accountTotal: 0);
  @override
  Future<ModelPointRecordAccount?> fetchAccountById({
    required String user,
    required String accountId,
  }) async {
    requests.refreshed.add(accountId);
    return ModelPointRecordAccount(
      id: accountId,
      accountName: accountId,
      category: 'personal',
      points: 42,
    );
  }

  @override
  Future<List<ModelPointRecordAccount>> fetchAccounts({
    required String user,
    String? category,
    String? searchQuery,
    required int offset,
    required int limit,
  }) async =>
      (await requests.fetch(
            category,
            searchQuery: searchQuery,
            offset: offset,
            limit: limit,
          ))
          .map(
            (id) => ModelPointRecordAccount(
              id: id,
              accountName: id,
              category: category!,
            ),
          )
          .toList();
  @override
  Future<ModelPointRecordAccount?> findAccountByEventId({
    required String eventId,
    required String user,
  }) async => requests.linkedPoints;

  @override
  Future<ModelPointRecordAccount> createAccount({
    required String name,
    required String user,
    required String? currency,
    required String category,
    String? eventId,
  }) async {
    requests.creates++;
    if (requests.createFails) throw StateError('create rejected');
    requests.createdDrafts.add((name, category, currency));
    if (requests.createGate case final gate?) await gate.future;
    return ModelPointRecordAccount(
      id: 'new',
      accountName: name,
      category: category,
    );
  }
}

class _Identity extends RepositoryLedgerAccountIdentity {
  _Identity(this.requests);
  final _Requests requests;

  @override
  Future<void> update({
    required ModelPersonalDataScope scope,
    required bool points,
    required String accountId,
    required String name,
    required AccountCategory category,
    required void Function() assertCurrent,
  }) async {
    assertCurrent();
    final rows = requests.allRows!;
    rows.remove(accountId);
    if (category == AccountCategory.personal) {
      rows.add(name);
      rows.sort();
    }
  }
}

/// Identical contract tests for both account controllers, without dynamic calls.
class _Harness {
  _Harness.accounting(ControllerAccountingList c)
    : controller = c,
      load = c.loadAccounts,
      loadMore = c.loadMoreAccounts,
      delete = ((id) => c.deleteAccount(accountId: id)),
      edit = c.editAccount,
      select = c.setCategory,
      search = c.applySearchQuery,
      ids = (() => c.accounts.map((a) => a.id).toList()),
      loading = (() => c.isLoading),
      hasMore = (() => c.hasMore),
      error = (() => c.loadError);
  _Harness.points(ControllerPointRecordList c)
    : controller = c,
      load = c.loadAccounts,
      loadMore = c.loadMoreAccounts,
      delete = ((id) => c.deleteAccount(accountId: id)),
      edit = c.editAccount,
      select = c.setCategory,
      search = c.applySearchQuery,
      ids = (() => c.accounts.map((a) => a.id).toList()),
      loading = (() => c.isLoading),
      hasMore = (() => c.hasMore),
      error = (() => c.loadError);
  final SafeChangeNotifier controller;
  final Future<void> Function({String? inputCategory, bool force}) load;
  final Future<void> Function() loadMore;
  final Future<void> Function(String) delete;
  final Future<EditorSaveResult> Function({
    required String accountId,
    required String name,
    required AccountCategory category,
  })
  edit;
  final Future<void> Function(String) select;
  final Future<void> Function(String) search;
  final List<String> Function() ids;
  final bool Function() loading;
  final bool Function() hasMore;
  final Object? Function() error;
}

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  test(
    'refresh reads only the changed account for accounting and points',
    () async {
      final auth = _Auth();
      addTearDown(auth.dispose);
      final accountingRequests = _Requests()..immediate = true;
      final pointsRequests = _Requests()..immediate = true;
      final accounting = ControllerAccountingList(
        service: _Accounting(accountingRequests),
        auth: auth,
      );
      final points = ControllerPointRecordList(
        service: _Points(pointsRequests),
        auth: auth,
      );
      addTearDown(accounting.dispose);
      addTearDown(points.dispose);
      await Future.wait([accounting.loadAccounts(), points.loadAccounts()]);
      final accountingId = accounting.accounts.single.id;
      final pointsId = points.accounts.single.id;
      await Future.wait([
        accounting.refreshAccount(accountingId),
        points.refreshAccount(pointsId),
      ]);
      expect(accountingRequests.categories, hasLength(1));
      expect(pointsRequests.categories, hasLength(1));
      expect(accountingRequests.refreshed, [accountingId]);
      expect(pointsRequests.refreshed, [pointsId]);
      expect(accounting.accounts.single.balance, 42);
      expect(points.accounts.single.points, 42);
    },
  );
  for (final pendingLookup in [true, false]) {
    testWidgets(
      'closing accounting source invalidates linked flow (lookup=$pendingLookup)',
      (tester) async {
        final auth = _Auth();
        final requests = _Requests()..immediate = true;
        final pending = pendingLookup
            ? Completer<ModelAccountingAccount?>()
            : null;
        requests.accountingLookup = pending;
        final service = _Accounting(requests);
        final controller = ControllerAccountingList(
          service: service,
          auth: auth,
        );
        addTearDown(controller.dispose);
        addTearDown(auth.dispose);
        final navigator = GlobalKey<NavigatorState>();
        late Route<void> source;
        final loc = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          Provider<ServiceAccounting>.value(
            value: service,
            child: MaterialApp(
              navigatorKey: navigator,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: TextButton(
                  onPressed: () {
                    source = MaterialPageRoute<void>(
                      builder: (context) => Scaffold(
                        body: TextButton(
                          onPressed: () => controller.handleAccounting(
                            context: context,
                            source: const ModelLinkedEntryDraft(
                              id: 'event',
                              name: 'Trip',
                              kind: LinkedLedgerSourceKind.schedule,
                            ),
                            sourceScope: (
                              changes: auth,
                              isCurrent: () => context.mounted,
                            ),
                          ),
                          child: const Text('Open linked accounting'),
                        ),
                      ),
                    );
                    navigator.currentState!.push(source);
                  },
                  child: const Text('Open source'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open source'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open linked accounting'));
        await tester.pumpAndSettle();
        if (!pendingLookup) {
          expect(find.text(loc.selectAccount), findsOneWidget);
        }
        navigator.currentState!.removeRoute(source);
        await tester.pumpAndSettle();
        pending?.complete(
          ModelAccountingAccount(
            id: 'old',
            accountName: 'Old wallet',
            category: 'personal',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(loc.selectAccount), findsNothing);
        expect(find.byType(PageAccountingDetail), findsNothing);
        expect(find.text('Open source'), findsOneWidget);
      },
    );
  }

  for (final revoke in [false, true]) {
    testWidgets(
      'linked points closes when its source or grant expires (grant=$revoke)',
      (tester) async {
        final auth = _Auth();
        final loc = lookupAppLocalizations(const Locale('en'));
        final grant = _PointsGrant();
        final modules = ControllerPageMain(
          auth: auth,
          loc: loc,
          initialLocale: const Locale('en'),
          serviceModule: grant,
        );
        final requests = _Requests()..immediate = true;
        if (revoke) {
          requests.linkedPoints = ModelPointRecordAccount(
            id: 'saved',
            accountName: 'Saved points',
            category: 'personal',
          );
        }
        final service = _Points(requests);
        final controller = ControllerPointRecordList(
          service: service,
          auth: auth,
        );
        addTearDown(controller.dispose);
        addTearDown(modules.dispose);
        addTearDown(auth.dispose);
        final navigator = GlobalKey<NavigatorState>();
        late Route<void> source;
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ControllerAuth>.value(value: auth),
              ChangeNotifierProvider<ControllerPageMain>.value(value: modules),
              ChangeNotifierProvider<ControllerPointRecordList>.value(
                value: controller,
              ),
              Provider<ServicePointRecord>.value(value: service),
            ],
            child: MaterialApp(
              navigatorKey: navigator,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: TextButton(
                  onPressed: () {
                    source = MaterialPageRoute<void>(
                      builder: (context) => Scaffold(
                        body: TextButton(
                          onPressed: () => openAuthorizedLinkedPointRecord(
                            context,
                            source: const ModelLinkedEntryDraft(
                              id: 'event',
                              name: 'trip',
                              kind: LinkedLedgerSourceKind.memory,
                            ),
                            sourceScope: (
                              changes: auth,
                              isCurrent: () => context.mounted,
                            ),
                          ),
                          child: const Text('Open linked points'),
                        ),
                      ),
                    );
                    navigator.currentState!.push(source);
                  },
                  child: const Text('Open source'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open source'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open linked points'));
        await tester.pumpAndSettle();
        if (revoke) {
          expect(find.byType(PagePointRecordDetail), findsOneWidget);
          await tester.tap(find.text(loc.manualEntry));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(AlertDialog), findsOneWidget);
          grant.granted = false;
          await modules.refreshModules();
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pumpAndSettle();
          expect(find.byType(PagePointRecordDetail), findsNothing);
          expect(find.text('Open linked points'), findsOneWidget);
        } else {
          expect(find.text(loc.selectAccount), findsOneWidget);
          navigator.currentState!.removeRoute(source);
          await tester.pumpAndSettle();
          expect(find.text('Open source'), findsOneWidget);
        }
        expect(find.byType(AlertDialog), findsNothing);
        expect(requests.deletes, 0);
      },
    );
  }

  for (final accounting in [true, false]) {
    group(accounting ? 'accounting' : 'points', () {
      late _Auth auth;
      late _Requests requests;
      late _Harness h;
      setUp(() {
        auth = _Auth();
        requests = _Requests();
        h = accounting
            ? _Harness.accounting(
                ControllerAccountingList(
                  service: _Accounting(requests),
                  auth: auth,
                  identityRepository: _Identity(requests),
                ),
              )
            : _Harness.points(
                ControllerPointRecordList(
                  service: _Points(requests),
                  auth: auth,
                  identityRepository: _Identity(requests),
                ),
              );
      });
      tearDown(() {
        if (!h.controller.notifierDisposed) h.controller.dispose();
        auth.dispose();
      });

      test('account overview loads bounded pages without duplicates', () async {
        requests.allRows = List.generate(45, (index) => 'account-$index');
        await h.load();
        expect(h.ids(), hasLength(20));
        expect(h.hasMore(), isTrue);
        await h.loadMore();
        expect(h.ids(), hasLength(40));
        expect(h.hasMore(), isTrue);
        await h.loadMore();
        expect(h.ids(), hasLength(45));
        expect(h.hasMore(), isFalse);
        expect(h.ids().toSet(), hasLength(45));
      });

      test(
        'editing re-reads the expanded search window and rebases offsets',
        () async {
          requests.allRows = List.generate(47, (i) => 'account-${i + 100}');
          await h.search('account');
          await h.loadMore();
          expect(h.ids(), hasLength(40));
          final renamed = await h.edit(
            accountId: 'account-105',
            name: 'account-999',
            category: AccountCategory.personal,
          );
          expect(await renamed.issues, isEmpty);
          expect(renamed.outsideFilter, isFalse);
          expect(h.ids(), requests.allRows!.take(40));
          final moved = await h.edit(
            accountId: 'account-110',
            name: 'account-110',
            category: AccountCategory.project,
          );
          expect(await moved.issues, isEmpty);
          expect(moved.outsideFilter, isTrue);
          expect(h.ids(), requests.allRows!.take(40));
          expect(requests.searches.last, 'account');
          await h.loadMore();
          expect(h.ids(), requests.allRows);
        },
      );

      test(
        'committed identity survives a stale append and failed refresh',
        () async {
          final rows = List.generate(47, (i) => 'account-${i + 100}');
          requests.allRows = rows;
          await h.search('account');
          await h.loadMore();
          requests.allRows = null;
          final stale = h.loadMore();
          final response = requests.pending.single;
          requests.allRows = rows;
          requests.onFetch = () => throw StateError('refresh failed');
          final result = await h.edit(
            accountId: 'account-110',
            name: 'account-110',
            category: AccountCategory.project,
          );
          expect(h.ids(), isNot(contains('account-110')));
          final issues = (await result.issues)!;
          expect(issues.single.kind, EditorSaveIssueKind.refresh);
          expect(result.outsideFilter, isTrue);
          response.complete(['account-110']);
          await stale;
          expect(h.ids(), hasLength(39));
          expect(h.ids(), isNot(contains('account-110')));
          requests.onFetch = null;
          expect(await issues.single.retry!(), isTrue);
          expect(h.ids(), rows.take(40));
          expect(requests.searches.last, 'account');
        },
      );

      test(
        'write rejection leaves rows; refresh failure retries without deleting',
        () async {
          requests.allRows = ['first', 'other'];
          await h.load();
          requests.deleteFails = true;
          await expectLater(h.delete('first'), throwsStateError);
          expect(h.ids(), ['first', 'other']);
          expect(h.error(), isNull);

          requests.deleteFails = false;
          requests.onFetch = () => throw StateError('refresh failed');
          await h.delete('first');
          expect(h.ids(), ['other']);
          expect(h.error(), isA<StateError>());
          requests.onFetch = null;
          await h.load();
          expect(h.ids(), ['other']);
          expect(h.error(), isNull);
          expect(requests.deletes, 2);
        },
      );

      test(
        'delete keeps the expanded window and rebases the next page',
        () async {
          requests.allRows = List.generate(45, (index) => 'account-$index');
          await h.search('account');
          await h.loadMore();
          expect(h.ids(), hasLength(40));
          await h.delete('account-3');
          expect(h.ids(), requests.allRows!.take(40));
          expect(requests.searches.last, 'account');
          expect(h.hasMore(), isTrue);
          await h.loadMore();
          expect(h.ids(), requests.allRows);
          expect(h.hasMore(), isFalse);
        },
      );

      for (final lateFailure in [false, true]) {
        testWidgets(
          'timeout releases shared load and late response cannot replace retry ($lateFailure)',
          (tester) async {
            final seed = h.load();
            requests.pending[0].complete(['existing']);
            await tester.pump();
            await seed;

            final first = h.load();
            final joined = h.load();
            expect(joined, same(first));
            expect(requests.pending, hasLength(2));
            await tester.pump(const Duration(seconds: 31));
            await Future.wait([first, joined]);
            expect(h.loading(), isFalse);
            expect(h.error(), isA<TimeoutException>());
            expect(h.ids(), ['existing']);

            final retry = h.load();
            expect(h.error(), isNull);
            expect(h.loading(), isTrue);
            expect(requests.categories, ['personal', 'personal', 'personal']);
            if (lateFailure) {
              requests.pending[1].completeError(StateError('late read'));
            } else {
              requests.pending[1].complete(['obsolete']);
            }
            await tester.pump();
            expect(h.ids(), ['existing']);
            expect(h.loading(), isTrue);
            expect(h.error(), isNull);
            requests.pending[2].complete(['latest']);
            await tester.pump();
            await retry;
            expect(h.ids(), ['latest']);
            expect(h.loading(), isFalse);
            expect(h.error(), isNull);
          },
        );
      }

      testWidgets('old category timeout cannot release a newer category load', (
        tester,
      ) async {
        final original = h.load();
        await tester.pump(const Duration(seconds: 20));
        final project = h.select('project');
        await tester.pump(const Duration(seconds: 11));
        await original;
        expect(h.loading(), isTrue);
        expect(h.error(), isNull);
        expect(h.ids(), isEmpty);
        requests.pending[0].complete(['old category']);
        await tester.pump();
        expect(h.loading(), isTrue);
        requests.pending[1].complete(['project']);
        await tester.pump();
        await project;
        expect(h.ids(), ['project']);
        expect(h.loading(), isFalse);
      });

      for (final action in ['account', 'storage', 'dispose']) {
        testWidgets('timeout after $action ignores errors and old responses', (
          tester,
        ) async {
          final old = h.load();
          if (action == 'account') {
            auth.switchAccount();
          } else if (action == 'storage') {
            auth.switchStorage();
          } else {
            h.controller.dispose();
          }
          var notifications = 0;
          if (!h.controller.notifierDisposed) {
            h.controller.addListener(() => notifications++);
          }
          await tester.pump(const Duration(seconds: 31));
          await old;
          expect(h.error(), isNull);
          expect(notifications, 0);
          requests.pending[0].completeError(StateError('old read'));
          await tester.pump();
          expect(h.ids(), isEmpty);
          expect(h.error(), isNull);
          expect(notifications, 0);
          if (action != 'dispose') {
            final current = h.load();
            requests.pending[1].complete(['current']);
            await tester.pump();
            await current;
            expect(h.ids(), ['current']);
            expect(h.loading(), isFalse);
          }
        });
      }

      test('same category shares the active request', () async {
        final first = h.load();
        final second = h.load();
        expect(identical(first, second), isTrue);
        expect(requests.categories, ['personal']);
        requests.pending.single.complete(['personal']);
        await Future.wait([first, second]);
        expect(h.ids(), ['personal']);
      });

      test('forced reload replaces an active first page only once', () async {
        final initial = h.load();
        final refresh = h.load(force: true);
        expect(h.load(force: true), same(refresh));
        expect(requests.pending, hasLength(1));
        requests.pending.first.complete(['obsolete']);
        await initial;
        await Future<void>.delayed(Duration.zero);
        expect(h.ids(), isEmpty);
        expect(requests.pending, hasLength(2));
        requests.pending.last.complete(['fresh']);
        await refresh;
        expect(h.ids(), ['fresh']);
      });

      test('synchronous service re-entry awaits the actual request', () async {
        Future<void>? joined;
        requests.onFetch = () {
          joined = h.load();
        };
        final first = h.load();
        expect(joined, same(first));
        var completed = false;
        unawaited(joined!.then((_) => completed = true));
        await Future<void>.delayed(Duration.zero);
        expect(completed, isFalse);
        requests.pending.single.complete(['personal']);
        await first;
        expect(completed, isTrue);
        expect(h.ids(), ['personal']);
      });

      test(
        'account change during loading notification returns safely',
        () async {
          var switched = false;
          h.controller.addListener(() {
            if (!switched && h.loading()) {
              switched = true;
              auth.switchAccount();
            }
          });
          final first = h.load();
          requests.pending.single.complete(['old account']);
          await first;
          expect(h.ids(), isEmpty);
          expect(h.loading(), isFalse);
        },
      );

      test(
        'new category wins even when the previous response arrives last',
        () async {
          final first = h.select('personal');
          final second = h.select('project');
          expect(requests.categories, ['personal', 'project']);
          requests.pending[1].complete(['project']);
          await second;
          requests.pending[0].complete(['personal']);
          await first;
          expect(h.ids(), ['project']);
          expect(h.loading(), isFalse);
        },
      );

      test(
        'old category failure does not replace new category state',
        () async {
          final first = h.select('personal');
          final second = h.select('project');
          requests.pending[0].completeError(StateError('old failure'));
          await first;
          expect(h.loading(), isTrue);
          expect(h.error(), isNull);
          requests.pending[1].complete(['project']);
          await second;
          expect(h.ids(), ['project']);
        },
      );

      test(
        'account change clears data and ignores late response without proxy update',
        () async {
          requests.immediate = true;
          await h.load();
          requests.immediate = false;
          final pending = h.load();
          auth.switchAccount();
          expect(h.ids(), isEmpty);
          requests.pending.single.complete(['old']);
          await pending;
          expect(h.ids(), isEmpty);
          expect(h.loading(), isFalse);
        },
      );

      test('storage switch invalidates a pending query', () async {
        final pending = h.load();
        auth.switchStorage();
        requests.pending.single.complete(['cloud']);
        await pending;
        expect(h.ids(), isEmpty);
        expect(h.loading(), isFalse);
      });

      test(
        'search is applied before paging and clearing restarts the list',
        () async {
          requests.immediate = true;
          await h.search('  family  ');
          await h.loadMore();
          expect(requests.searches, everyElement('family'));

          requests.searches.clear();
          await h.search('');
          expect(requests.searches, ['']);
        },
      );

      test('disposal prevents late data mutation', () async {
        final pending = h.load();
        h.controller.dispose();
        requests.pending.single.complete(['late']);
        await pending;
        expect(h.ids(), isEmpty);
      });

      testWidgets(
        'picker categories are isolated from each other and the parent',
        (tester) async {
          requests.immediate = true;
          if (accounting) {
            final controller = h.controller as ControllerAccountingList;
            await tester.pumpWidget(
              MultiProvider(
                providers: [
                  ChangeNotifierProvider<ControllerAuth>.value(value: auth),
                  Provider<ServiceAccounting>.value(
                    value: _Accounting(requests),
                  ),
                ],
                child: _app(
                  Builder(
                    builder: (context) => TextButton(
                      onPressed: () => controller.handleAccounting(
                        context: context,
                        source: ModelLinkedEntryDraft(
                          id: 'event',
                          name: 'Trip to Taipei',
                          kind: LinkedLedgerSourceKind.schedule,
                          date: DateTime(2026, 5, 28),
                        ),
                        sourceScope: (
                          changes: auth,
                          isCurrent: () => context.mounted,
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            );
          } else {
            final controller = h.controller as ControllerPointRecordList;
            final modules = ControllerPageMain(
              auth: auth,
              loc: lookupAppLocalizations(const Locale('en')),
              initialLocale: const Locale('en'),
              serviceModule: _PointsGrant(),
            );
            addTearDown(modules.dispose);
            await tester.pumpWidget(
              MultiProvider(
                providers: [
                  ChangeNotifierProvider<ControllerAuth>.value(value: auth),
                  ChangeNotifierProvider<ControllerPageMain>.value(
                    value: modules,
                  ),
                  ChangeNotifierProvider<ControllerPointRecordList>.value(
                    value: controller,
                  ),
                  Provider<ServicePointRecord>.value(value: _Points(requests)),
                ],
                child: _app(
                  Builder(
                    builder: (context) => TextButton(
                      onPressed: () => openAuthorizedLinkedPointRecord(
                        context,
                        source: ModelLinkedEntryDraft(
                          id: 'event',
                          name: 'Trip to Taipei',
                          kind: LinkedLedgerSourceKind.memory,
                          date: DateTime(2026, 5, 28),
                        ),
                        sourceScope: (
                          changes: auth,
                          isCurrent: () => context.mounted,
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            );
          }
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
          expect(find.text('personal account'), findsOneWidget);
          final loc = lookupAppLocalizations(const Locale('en'));
          await tester.tap(
            find.widgetWithText(
              ChoiceChip,
              accounting ? loc.accountProject : loc.pointGroup,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('project account'), findsOneWidget);
          await tester.tap(
            find.widgetWithText(ChoiceChip, loc.accountPersonal),
          );
          await tester.pumpAndSettle();
          expect(find.text('personal account'), findsOneWidget);
          expect(h.ids(), isEmpty);
          // Creating in the isolated picker also refreshes the parent list.
          await tester.tap(find.widgetWithIcon(TextButton, Icons.add));
          await tester.pumpAndSettle();
          final form = find.byType(WidgetsLedgerAccountForm);
          expect(
            tester.widget<WidgetsLedgerAccountForm>(form).category,
            AccountCategory.personal,
          );
          await tester.tap(
            find.descendant(
              of: form,
              matching: find.widgetWithText(ListTile, loc.categoryLabel),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(accounting ? loc.accountProject : loc.pointGroup).last,
          );
          await tester.pumpAndSettle();
          final fields = find.descendant(
            of: form,
            matching: find.byType(TextFormField),
          );
          await tester.enterText(fields.first, '  New account  ');
          expect(fields, findsNWidgets(accounting ? 2 : 1));
          if (accounting) await tester.enterText(fields.last, 'jpy');
          await tester.pump();
          final submit = find.widgetWithText(FilledButton, loc.accountCreate);
          requests.createFails = true;
          await tester.tap(submit);
          await tester.pumpAndSettle();
          expect(form, findsOneWidget);
          expect(find.text('  New account  '), findsOneWidget);
          expect(find.text(loc.unknownError), findsOneWidget);
          requests.createFails = false;
          await tester.tap(submit);
          await tester.pumpAndSettle();
          expect(requests.creates, 2);
          expect(requests.createdDrafts, [
            ('New account', 'project', accounting ? 'JPY' : null),
          ]);
          expect(h.ids(), ['personal account']);
          expect(find.text('Trip to Taipei'), findsOneWidget);
          expect(find.text('May 28, 2026'), findsOneWidget);
          expect(find.text(loc.ledgerAllAccountEntries), findsOneWidget);
          if (accounting) {
            final detail = tester.widget<PageAccountingDetail>(
              find.byType(PageAccountingDetail),
            );
            expect(detail.account.id, 'new');
            expect(detail.linkedEvent?.id, 'event');
            expect(detail.linkedEvent?.name, 'Trip to Taipei');
          } else {
            final detail = tester.widget<PagePointRecordDetail>(
              find.byType(PagePointRecordDetail),
            );
            expect(detail.account.id, 'new');
            expect(detail.linkedEvent?.id, 'event');
            expect(detail.linkedEvent?.name, 'Trip to Taipei');
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    });
  }

  test(
    'account-list completion cannot create an account under a switched user',
    () async {
      final auth = _Auth();
      final requests = _Requests();
      final service = _Accounting(requests);
      final controller = ControllerAccountingList(service: service, auth: auth);
      final creation = controller.createAccount(name: 'name');
      final check = expectLater(creation, throwsStateError);
      auth.switchAccount();
      requests.pending.single.complete(['old account']);
      await check;
      expect(service.creates, 0);
      expect(controller.mainCurrency, isNull);
      controller.dispose();
      auth.dispose();
    },
  );

  test(
    'overview creation uses the draft and retains the original category and search',
    () async {
      final auth = _Auth();
      addTearDown(auth.dispose);
      final accountingRequests = _Requests()..immediate = true;
      final pointsRequests = _Requests()..immediate = true;
      final accounting = ControllerAccountingList(
        service: _Accounting(accountingRequests),
        auth: auth,
      );
      final points = ControllerPointRecordList(
        service: _Points(pointsRequests),
        auth: auth,
      );
      addTearDown(accounting.dispose);
      addTearDown(points.dispose);

      await accounting.applySearchQuery('wallet');
      await points.applySearchQuery('wallet');
      final savedAccounting = await accounting.createAccount(
        name: 'Travel',
        accountCategory: AccountCategory.project,
        requestedCurrency: 'USD',
      );
      final savedPoints = await points.createAccount(
        name: 'Team',
        accountCategory: AccountCategory.project,
      );

      expect(accountingRequests.createdDrafts, [('Travel', 'project', 'USD')]);
      expect(pointsRequests.createdDrafts, [('Team', 'project', null)]);
      expect(await savedAccounting.feedback.issues, isEmpty);
      expect(await savedPoints.feedback.issues, isEmpty);
      expect(savedAccounting.feedback.outsideFilter, isTrue);
      expect(savedPoints.feedback.outsideFilter, isTrue);
      expect(accountingRequests.categories.last, 'personal');
      expect(pointsRequests.categories.last, 'personal');
      expect(accountingRequests.searches.last, 'wallet');
      expect(pointsRequests.searches.last, 'wallet');
    },
  );

  test(
    'account creation preserves newer browse intent before and during save',
    () async {
      final auth = _Auth();
      final accountingRequests = _Requests()..immediate = true;
      final pointsRequests = _Requests()
        ..immediate = true
        ..createGate = Completer<void>();
      final accounting = ControllerAccountingList(
        service: _Accounting(accountingRequests),
        auth: auth,
      );
      final points = ControllerPointRecordList(
        service: _Points(pointsRequests),
        auth: auth,
      );
      addTearDown(auth.dispose);
      addTearDown(accounting.dispose);
      addTearDown(points.dispose);

      final browse = accounting.captureAccountBrowse();
      await accounting.applySearchQuery('latest');
      final account = await accounting.createAccount(
        name: 'Travel',
        accountCategory: AccountCategory.project,
        requestedCurrency: 'USD',
        canRefresh: browse,
      );
      expect(account.account.id, 'new');
      expect(accounting.searchQuery, 'latest');
      expect(accounting.category, AccountCategory.personal.name);

      final saving = points.createAccount(
        name: 'Team',
        accountCategory: AccountCategory.project,
      );
      points.updateSearchQueryDebounced('queued');
      pointsRequests.createGate!.complete();
      expect((await saving).account.id, 'new');
      expect(points.category, AccountCategory.personal.name);
      expect(pointsRequests.categories, isEmpty);
    },
  );

  test(
    'cover upload survives a same-account refresh but not removal',
    () async {
      final auth = _Auth();
      final service = _Accounting(_Requests()..immediate = true);
      final controller = ControllerAccountingList(service: service, auth: auth);
      addTearDown(auth.dispose);
      addTearDown(controller.dispose);
      await controller.loadAccounts();
      final id = controller.accounts.single.id;
      final original = controller.accounts.single;
      final refreshedTarget = controller.captureAccountImageTarget(id);
      final refreshedImage = _PendingAccountImage();
      final upload = controller.updateAccountImage(
        id,
        refreshedImage,
        isTargetCurrent: refreshedTarget,
      );
      await controller.loadAccounts(force: true);
      expect(identical(controller.accounts.single, original), isFalse);
      refreshedImage.bytes.complete(Uint8List(1));
      await upload;
      expect(service.uploadedImages, [id]);

      final removedTarget = controller.captureAccountImageTarget(id);
      final removedImage = _PendingAccountImage();
      final removedUpload = controller.updateAccountImage(
        id,
        removedImage,
        isTargetCurrent: removedTarget,
      );
      service.requests.allRows = [];
      await controller.loadAccounts(force: true);
      removedImage.bytes.complete(Uint8List(1));
      await removedUpload;
      expect(service.uploadedImages, [id]);
    },
  );

  testWidgets('overview retries without hiding existing cards', (tester) async {
    var retries = 0;
    Future<void> show({required bool failed, required int count}) =>
        tester.pumpWidget(
          _app(
            Scaffold(
              body: WidgetsLedgerAccountOverview(
                search: const TextField(),
                loading: false,
                failed: failed,
                onRetry: () => retries++,
                itemCount: count,
                itemBuilder: (_, _) => const Text('Existing account'),
              ),
            ),
          ),
        );
    await show(failed: true, count: 1);
    final loc = AppLocalizations.of(tester.element(find.byType(TextField)))!;
    expect(find.text('Existing account'), findsOneWidget);
    expect(find.text(loc.ledgerAccountOverviewEmpty), findsNothing);
    await tester.tap(find.text(loc.retry));
    expect(retries, 1);
    await show(failed: false, count: 0);
    expect(find.text(loc.ledgerAccountOverviewEmpty), findsOneWidget);
    expect(find.text(loc.retry), findsNothing);
  });

  testWidgets('account creator keeps its values after a failed save', (
    tester,
  ) async {
    String? name;
    String? currency;
    AccountCategory? category;
    var attempts = 0;
    bool? saved;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              saved = await showLedgerAccountCreator(
                context,
                scope: (
                  changes: const AlwaysStoppedAnimation(true),
                  isCurrent: () => true,
                ),
                points: false,
                category: AccountCategory.project,
                currency: 'USD',
                onSave: (draft) async {
                  if (++attempts == 1) throw StateError('Save unavailable');
                  name = draft.name;
                  currency = draft.currency;
                  category = draft.category;
                  return null;
                },
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    expect(tester.widget<TextField>(fields.last).controller!.text, 'USD');
    await tester.enterText(fields.first, '   ');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(name, isNull);
    expect(attempts, 0);
    expect(find.byType(WidgetsLedgerAccountForm), findsOneWidget);
    await tester.enterText(fields.first, '  Trip  ');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(saved, isNull);
    expect(tester.widget<TextField>(fields.first).controller!.text, '  Trip  ');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(name, 'Trip');
    expect(currency, 'USD');
    expect(category, AccountCategory.project);
    expect(saved, isTrue);
    expect(tester.takeException(), isNull);
  });
}
