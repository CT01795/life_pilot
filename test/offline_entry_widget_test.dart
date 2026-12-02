import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_account_verification_gate.dart';
import 'package:life_pilot/auth/widgets_offline_access.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_schedule_card.dart';
import 'package:provider/provider.dart';
import 'package:sembast/sembast_memory.dart';

class _Auth extends ControllerAuth {
  _Auth(LocalDataStore store, {required this.blocked})
    : super(localStore: store);
  bool blocked;
  @override
  bool get isLoggedIn => blocked;
  @override
  bool get accountVerificationBlocked => blocked;
  @override
  bool get accountVerificationFailed => blocked;
}

void main() {
  late Database db;
  late LocalDataStore store;
  late AppLocalizations loc;
  const account = 'local@example.test';

  setUp(() async {
    db = await databaseFactoryMemory.openDatabase('offline-entry-widget.db');
    store = LocalDataStore.withDatabase(db);
    loc = await AppLocalizations.delegate.load(const Locale('zh'));
  });
  tearDown(() async {
    await db.close();
    await databaseFactoryMemory.deleteDatabase('offline-entry-widget.db');
  });

  Future<void> showApp(WidgetTester tester, {required bool blocked}) async {
    final auth = _Auth(store, blocked: blocked);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<ControllerAuth>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) =>
              AccountVerificationGate(child: child!, onRetry: () {}),
          home: Scaffold(
            body: blocked
                ? const Text('protected content')
                : const OfflineAccessButton(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final blocked in [true, false]) {
    testWidgets(
      'offline roster opens on the visible navigator (blocked=$blocked)',
      (tester) async {
        await tester.runAsync(() async {
          final now = DateTime.now().toUtc();
          await store.setPreferredLocation(account, DataStorageLocation.local);
          await store.replaceOfflineProfile(account, {
            'version': 1,
            'account': account,
            'user_id': 'local-id',
            'verified_at': now
                .subtract(const Duration(minutes: 1))
                .toIso8601String(),
            'expires_at': now.add(const Duration(days: 1)).toIso8601String(),
            'salt': 'test-credential',
          }, isCurrent: () => true);
        });
        await showApp(tester, blocked: blocked);
        await tester.tap(find.text(loc.offlineUseDevice));
        await tester.pumpAndSettle();
        expect(find.text(account), findsOneWidget);
        expect(find.text(loc.offlinePin), findsOneWidget);
        expect(find.text('protected content'), findsNothing);
        await tester.tap(find.text(loc.cancel));
        await tester.pumpAndSettle();
        expect(find.text(loc.offlinePin), findsNothing);
      },
    );
  }

  testWidgets('an empty local roster gives actionable guidance', (
    tester,
  ) async {
    await showApp(tester, blocked: false);
    await tester.tap(find.text(loc.offlineUseDevice));
    await tester.pumpAndSettle();
    expect(find.text(loc.offlineNoEligibleAccounts), findsOneWidget);
    expect(find.text(loc.offlinePin), findsNothing);
  });

  testWidgets('offline home cards do not need the cloud dashboard', (
    tester,
  ) async {
    final event = CalendarEvent(
      id: 'local-event',
      name: 'Home offline schedule',
      startDate: DateTime.now().add(const Duration(days: 1)),
    );
    String? completed;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: DashboardBody(
            onRefresh: () async {},
            sections: [
              TodayLifeOverviewCard(
                offlineSummary: (
                  events: [event],
                  accounting: {'id': 'wallet'},
                  points: null,
                  currency: 'TWD',
                  accountingToday: 1234,
                  pointsToday: 0,
                ),
                onSchedulePressed: () {},
                onAccountingPressed: () {},
                onPointsPressed: () {},
                onAccountingQuickAdd: null,
                onPointsQuickAdd: null,
              ),
              TodayScheduleCard(
                isExpanded: true,
                onExpansionChanged: (_) {},
                offlineEvents: [event],
                onOfflineComplete: (event) async => completed = event.id,
                onOpenOfflineCalendar: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.todayLifeOverview), findsOneWidget);
    expect(find.text(loc.findRecommendedEvent), findsNothing);
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(completed, event.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared dashboard retry calls only the injected action', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: DashboardBody(
            failed: true,
            onRefresh: () async {
              retries++;
            },
            sections: const [Text('stale data')],
          ),
        ),
      ),
    );
    expect(find.text('stale data'), findsNothing);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(retries, 1);
    expect(tester.takeException(), isNull);
  });
}
