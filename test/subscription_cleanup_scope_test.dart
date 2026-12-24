import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/controller_date_cleanup_refresh.dart';
import 'package:life_pilot/subscription/model_subscription_cleanup_preview.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';

class _Auth extends ControllerAuth {
  String account = 'one@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;
  bool admin = true;
  int refreshed = 0;
  bool failFirstDateRefresh = false;
  final refreshedModules = <Set<PersonalCleanupModule>>[];
  @override
  String get currentAccount => account;
  @override
  DataStorageLocation get preferredStorage => storage;
  @override
  bool get isSysAdmin => admin;
  @override
  bool get accountVerificationBlocked => false;
  @override
  Future<void> refreshAfterPersonalDataCleanup() async {
    refreshed++;
  }

  @override
  DateCleanupRefresh prepareDateCleanupRefresh() => (modules) async {
    refreshed++;
    refreshedModules.add(Set.of(modules));
    return failFirstDateRefresh && refreshed == 1
        ? {PersonalCleanupModule.memories}
        : {};
  };
}

class _DateRepository extends RepositoryPersonalDateCleanup {
  final calls =
      <(DataStorageLocation, DateTime, Set<PersonalCleanupModule>, String?)>[];
  bool failFirstPreview = false;
  bool staleFirstApply = false;
  bool empty = false;
  int previews = 0, applies = 0;

  @override
  Future<PersonalDateCleanupPreview> run({
    required String owner,
    required DataStorageLocation storage,
    required DateTime cutoff,
    required Set<PersonalCleanupModule> modules,
    required void Function() ensureCurrent,
    String? confirmedToken,
  }) async {
    ensureCurrent();
    calls.add((storage, cutoff, Set.of(modules), confirmedToken));
    if (confirmedToken == null) {
      if (++previews == 1 && failFirstPreview) {
        throw StateError('preview unavailable');
      }
    } else if (++applies == 1 && staleFirstApply) {
      throw StateError('personal_date_cleanup_preview_changed');
    }
    return PersonalDateCleanupPreview(
      staleFirstApply && previews > 2 ? 'new-token' : 'token',
      empty ? 0 : 1,
      0,
      changedModules: modules,
    );
  }
}

class _Service extends ServiceSubscription {
  Completer<List<SubscriptionCleanupPreview>>? pending;
  int previews = 0, cleanups = 0;
  @override
  Future<List<SubscriptionCleanupPreview>> fetchCleanupPreview({
    String? email,
  }) async {
    previews++;
    return pending?.future ?? [];
  }

  @override
  Future<Map<String, dynamic>> cleanupData({
    String? email,
    required String mode,
  }) async {
    cleanups++;
    return {};
  }
}

void main() {
  test('only known quota failures offer the relevant cleanup action', () {
    expect(cloudQuotaResource(StateError('unavailable')), isNull);
    expect(cloudQuotaResource('LIFE_PILOT_PLUS_REQUIRED:images'), isNull);
    expect(
      cloudQuotaResource('LIFE_PILOT_QUOTA_REACHED:calendar_events:6:6'),
      'calendar_events',
    );
    expect(supportsQuotaDateCleanup('calendar_events'), isTrue);
    expect(supportsQuotaDateCleanup('recommended_events'), isFalse);
  });

  late _Auth auth;
  late _Service service;
  Future<AppLocalizations> mount(
    WidgetTester tester, {
    _DateRepository? dateRepository,
    DataStorageLocation storage = DataStorageLocation.cloud,
  }) async {
    auth = _Auth()..storage = storage;
    service = _Service();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<ControllerAuth>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SubscriptionDataCleanup(
              service: service,
              dateOnly: dateRepository != null,
              dateRepository:
                  dateRepository ?? const RepositoryPersonalDateCleanup(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return AppLocalizations.of(
      tester.element(find.byType(SubscriptionDataCleanup)),
    )!;
  }

  for (final storage in [
    DataStorageLocation.local,
    DataStorageLocation.cloud,
  ]) {
    testWidgets(
      '$storage preview retry retains selection and stale data needs fresh confirmation',
      (tester) async {
        final repository = _DateRepository()
          ..failFirstPreview = true
          ..staleFirstApply = true;
        final loc = await mount(
          tester,
          dateRepository: repository,
          storage: storage,
        );
        await tester.tap(find.text(loc.dataCleanupByDate));
        await tester.pumpAndSettle();
        final picker = tester.element(find.byType(DatePickerDialog));
        await tester.tap(
          find.text(MaterialLocalizations.of(picker).okButtonLabel),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckboxListTile, loc.memoryTrace),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, loc.continueLabel));
        await tester.pumpAndSettle();
        expect(find.text(loc.dataCleanupPreviewFailed), findsOneWidget);
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(repository.applies, 0);
        await tester.tap(find.widgetWithText(FilledButton, loc.retry));
        await tester.pumpAndSettle();
        expect(repository.applies, 0);
        await tester.tap(
          find.widgetWithText(FilledButton, loc.dataCleanupConfirmTitle),
        );
        await tester.pumpAndSettle();
        expect(repository.calls.map((call) => call.$4), [
          null,
          null,
          'token',
          null,
        ]);
        expect(find.text(loc.dataCleanupDateChanged), findsOneWidget);
        expect(auth.refreshed, 0);
        await tester.tap(
          find.widgetWithText(FilledButton, loc.dataCleanupConfirmTitle),
        );
        await tester.pumpAndSettle();
        expect(repository.calls.map((call) => call.$4), [
          null,
          null,
          'token',
          null,
          'new-token',
        ]);
        for (final call in repository.calls) {
          expect(call.$1, storage);
          expect(call.$2, repository.calls.first.$2);
          expect(call.$3, {PersonalCleanupModule.memories});
        }
        expect(auth.refreshed, 1);
      },
    );

    testWidgets(
      '$storage forwards only the selected modules after choosing a date',
      (tester) async {
        final repository = _DateRepository();
        final loc = await mount(
          tester,
          dateRepository: repository,
          storage: storage,
        );
        auth.failFirstDateRefresh = storage == DataStorageLocation.cloud;
        await tester.tap(find.text(loc.dataCleanupByDate));
        await tester.pumpAndSettle();
        final datePicker = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        final material = MaterialLocalizations.of(
          tester.element(find.byType(DatePickerDialog)),
        );
        expect(repository.calls, isEmpty);
        await tester.tap(find.text(material.okButtonLabel));
        await tester.pumpAndSettle();
        final proceed = find.widgetWithText(FilledButton, loc.continueLabel);
        expect(tester.widget<FilledButton>(proceed).onPressed, isNull);
        await tester.tap(
          find.widgetWithText(CheckboxListTile, loc.memoryTrace),
        );
        if (auth.failFirstDateRefresh) {
          await tester.tap(
            find.widgetWithText(CheckboxListTile, loc.accountRecords),
          );
        }
        await tester.pumpAndSettle();
        await tester.tap(proceed);
        await tester.pumpAndSettle();
        expect(repository.calls, hasLength(1));
        final (source, cutoff, modules, previewToken) = repository.calls.single;
        expect(source, storage);
        expect(cutoff, datePicker.initialDate);
        expect(modules, {
          PersonalCleanupModule.memories,
          if (auth.failFirstDateRefresh) PersonalCleanupModule.accounting,
        });
        expect(previewToken, isNull);
        expect(find.textContaining(loc.memoryTrace), findsOneWidget);
        expect(find.text(loc.dataStorageTitle), findsOneWidget);
        expect(
          find.text(
            storage == DataStorageLocation.local
                ? loc.dataStorageLocal
                : loc.dataStorageCloud,
          ),
          findsOneWidget,
        );
        expect(find.text(material.formatFullDate(cutoff)), findsOneWidget);
        expect(find.text(loc.dataCleanupCutoffExcluded), findsOneWidget);
        expect(find.text(loc.dataCleanupRecordsRemoved), findsOneWidget);
        expect(find.text(loc.dataCleanupMonthlyRollups), findsOneWidget);
        expect(
          find.textContaining(loc.dataCleanupGameProgressWarning),
          findsNothing,
        );
        await tester.tap(
          find.widgetWithText(FilledButton, loc.dataCleanupConfirmTitle),
        );
        await tester.pumpAndSettle();
        expect(repository.calls, hasLength(2));
        final (applySource, applyCutoff, applyModules, token) =
            repository.calls.last;
        expect(applySource, source);
        expect(applyCutoff, cutoff);
        expect(applyModules, modules);
        expect(token, 'token');
        expect(auth.refreshedModules, [modules]);
        if (auth.failFirstDateRefresh) {
          expect(
            find.textContaining(loc.dataCleanupRefreshFailed),
            findsOneWidget,
          );
          await tester.tap(find.widgetWithText(SnackBarAction, loc.retry));
          await tester.pumpAndSettle();
          expect(auth.refreshed, 2);
          expect(auth.refreshedModules.last, {PersonalCleanupModule.memories});
          expect(repository.calls, hasLength(2));
        }
      },
    );
  }

  testWidgets('empty date preview never offers deletion', (tester) async {
    final repository = _DateRepository()..empty = true;
    final loc = await mount(tester, dateRepository: repository);
    await tester.tap(find.text(loc.dataCleanupByDate));
    await tester.pumpAndSettle();
    final picker = tester.element(find.byType(DatePickerDialog));
    await tester.tap(find.text(MaterialLocalizations.of(picker).okButtonLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, loc.memoryTrace));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, loc.continueLabel));
    await tester.pumpAndSettle();
    expect(find.text(loc.dataCleanupDateNothing), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, loc.dataCleanupConfirmTitle),
      findsNothing,
    );
    expect(repository.applies, 0);
  });

  testWidgets('confirmed same-scope cleanup executes once and refreshes', (
    tester,
  ) async {
    final loc = await mount(tester);
    await tester.tap(find.text(loc.dataCleanupAction));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(loc.dataCleanupAll));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(loc.confirm));
    await tester.pumpAndSettle();
    expect(service.previews, 1);
    expect(service.cleanups, 1);
    expect(auth.refreshed, 1);
  });

  testWidgets('quota prompt provides a non-destructive route to date cleanup', (
    tester,
  ) async {
    auth = _Auth()..storage = DataStorageLocation.local;
    addTearDown(auth.dispose);
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      ChangeNotifierProvider<ControllerAuth>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showCloudQuotaGuidance(
                  context,
                  message: 'Transfer exceeds quota',
                  resource: 'accounting_detail',
                ),
                child: const Text('Show quota guidance'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show quota guidance'));
    await tester.pumpAndSettle();
    expect(find.text(loc.subscriptionPlansTitle), findsNWidgets(2));
    await tester.tap(find.widgetWithText(TextButton, loc.dataCleanupByDate));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionDataCleanup), findsOneWidget);
    expect(find.text(loc.dataCleanupAction), findsNothing);
    expect(auth.refreshed, 0);
  });
  for (final change in ['account', 'storage', 'role']) {
    for (final stage in ['preview', 'confirmation']) {
      testWidgets('$change changed during $stage never clears another scope', (
        tester,
      ) async {
        final loc = await mount(tester);
        if (stage == 'preview') {
          service.pending = Completer<List<SubscriptionCleanupPreview>>();
        }
        await tester.tap(find.text(loc.dataCleanupAction));
        if (stage == 'preview') {
          await tester.pump();
        } else {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.text(loc.dataCleanupAll));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        }
        switch (change) {
          case 'account':
            auth.account = 'two@example.com';
          case 'storage':
            auth.storage = DataStorageLocation.local;
          case 'role':
            auth.admin = false;
        }
        if (stage == 'preview') {
          service.pending!.complete([]);
        } else {
          await tester.tap(find.text(loc.confirm));
        }
        await tester.pumpAndSettle();
        expect(service.cleanups, 0);
        expect(auth.refreshed, 0);
        expect(find.byType(AlertDialog), findsNothing);
      });
    }
  }
}
