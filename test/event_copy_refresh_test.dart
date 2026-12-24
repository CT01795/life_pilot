import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/event_copy_flow.dart'
    show showEventCopyRefreshResult;
import 'package:life_pilot/event/model_event_copy.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets('copy feedback retries refresh without resending the write', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var writes = 0;
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                writes++;
                await showEventCopyRefreshResult(
                  context,
                  EventCopyRefresh(() => true, [
                    () async {
                      if (++reads == 1) throw StateError('refresh failed');
                    },
                  ]),
                );
              },
              child: const Text('Confirm copy'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Confirm copy'));
    await tester.pumpAndSettle();
    expect(
      find.text('${loc.editorSaved} · ${loc.copyRefreshPending}'),
      findsOneWidget,
    );
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect((writes, reads), (1, 2));
  });

  test(
    'refresh retries only the failed read after a successful copy',
    () async {
      var active = true;
      var listReads = 0;
      var usageReads = 0;
      final refresh = EventCopyRefresh(() => active, [
        () async {
          listReads++;
        },
        () async {
          if (++usageReads == 1) throw StateError('offline');
        },
      ]);
      await refresh.run();
      expect(refresh.canRetry, isTrue);
      await refresh.run();
      expect((listReads, usageReads), (1, 2));
      expect(refresh.canRetry, isFalse);

      final stale = EventCopyRefresh(() => active, [
        () async {
          listReads++;
        },
      ]);
      active = false;
      await stale.run();
      expect(stale.canRetry, isFalse);
      expect(listReads, 1);
    },
  );

  test('local copy lists only authorized local destinations', () {
    expect(localEventCopyDestinations((_) => true), [
      EventCopyDestination.calendar,
      EventCopyDestination.memory,
    ]);
    expect(
      localEventCopyDestinations(
        (name) => name == EventCopyDestination.memory.tableName,
      ),
      [EventCopyDestination.memory],
    );
  });
}
