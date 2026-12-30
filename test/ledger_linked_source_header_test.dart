import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_detail_header.dart';

void main() {
  testWidgets('only linked entries show source and the actual account scope', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final loc = lookupAppLocalizations(const Locale('en'));
    Future<void> show(ModelLinkedEntryDraft? event, {bool filtered = false}) =>
        tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: WidgetsLedgerDetailHeader(
                  linkedSource: event == null
                      ? null
                      : (event: event, accountName: 'Trip wallet'),
                  periodSummary: const Text('Period totals'),
                  datePicker: const SizedBox.shrink(),
                  onManualEntry: null,
                  filters: const SizedBox.shrink(),
                  loading: false,
                  failed: false,
                  empty: false,
                  filtered: filtered,
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );
    await show(null);
    expect(find.text('Period totals'), findsOneWidget);
    expect(find.text(loc.ledgerAllAccountEntries), findsNothing);
    expect(find.textContaining('Trip wallet'), findsNothing);

    await show(
      ModelLinkedEntryDraft(
        id: 'a',
        name: 'Train trip',
        date: DateTime.utc(2026, 5, 28),
        kind: LinkedLedgerSourceKind.schedule,
      ),
    );
    expect(find.text(loc.ledgerSourceSchedule), findsOneWidget);
    expect(find.text('Train trip'), findsOneWidget);
    expect(find.text('May 28, 2026'), findsOneWidget);
    expect(find.text('${loc.accountName} · Trip wallet'), findsOneWidget);
    expect(find.text(loc.ledgerAllAccountEntries), findsOneWidget);

    await show(
      const ModelLinkedEntryDraft(
        id: 'b',
        name: 'A memory without a date',
        kind: LinkedLedgerSourceKind.memory,
      ),
      filtered: true,
    );
    expect(find.text(loc.eventMemory), findsOneWidget);
    expect(find.text(loc.ledgerUndated), findsOneWidget);
    expect(find.text(loc.ledgerAllAccountEntries), findsNothing);
    expect(find.text(loc.ledgerAccountFilteredEntries), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
