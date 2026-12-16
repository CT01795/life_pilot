import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/memory_trace/widgets_memory_export_scope.dart';

void main() {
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
                  if (await confirmMemoryExportScope(
                    context,
                    storage: storage,
                    scope: (changes: active, isCurrent: () => active.value),
                  )) {
                    exports++;
                  }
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
