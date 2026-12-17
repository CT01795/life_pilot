import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/memory_trace/widgets_memory_export_scope.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';

void main() {
  testWidgets(
    'completed export does not show feedback after leaving its source',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final nav = GlobalKey<NavigatorState>();
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final finished = Completer<FileExportResult>();
      var started = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                child: const Text('Open'),
                onPressed: () => runMemoryExport(
                  context,
                  storage: DataStorageLocation.local,
                  scope: (changes: active, isCurrent: () => active.value),
                  export: () {
                    started++;
                    return finished.future;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, loc.exportExcel));
      await tester.pumpAndSettle();
      expect(started, 1);
      nav.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Other module')),
        ),
      );
      await tester.pumpAndSettle();
      finished.complete((
        status: FileExportStatus.success,
        path: 'memories.xlsx',
      ));
      await tester.pumpAndSettle();
      expect(find.text('Other module'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    },
  );

  for (final storage in [
    DataStorageLocation.local,
    DataStorageLocation.cloud,
  ]) {
    testWidgets('memory export shows and protects the ${storage.name} scope', (
      tester,
    ) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      var exports = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  await runMemoryExport(
                    context,
                    storage: storage,
                    scope: (changes: active, isCurrent: () => active.value),
                    export: () async {
                      exports++;
                      return (status: FileExportStatus.empty, path: null);
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          storage == DataStorageLocation.local
              ? loc.memoryExportDeviceScope
              : loc.memoryExportCloudScope,
        ),
        findsOneWidget,
      );
      expect(exports, 0);
      await tester.tap(find.widgetWithText(FilledButton, loc.exportExcel));
      await tester.pumpAndSettle();
      expect(exports, 1);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      active.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(exports, 1);
    });
  }
}
