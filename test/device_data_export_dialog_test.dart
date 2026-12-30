import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/widgets_device_data_export_dialog.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_personal_excel_scope.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  Future<void> open(
    WidgetTester tester, {
    required ValueNotifier<bool> active,
    required ControllerFileExport controller,
    required Future<String?> Function() writer,
    DataStorageLocation storage = DataStorageLocation.local,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Export settings'),
              onPressed: () => showDeviceDataExport(
                context,
                scope: (changes: active, isCurrent: () => active.value),
                selection: PersonalExcelScope(storage, const [
                  TableNames.calendarEvents,
                  TableNames.accountingDetail,
                ]),
                controller: controller,
                export: () => controller.run(writer),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('confirms the authorized scope and retries without changing it', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    final controller = ControllerFileExport();
    addTearDown(active.dispose);
    addTearDown(controller.dispose);
    final file = Completer<String?>();
    var attempts = 0;
    await open(
      tester,
      active: active,
      controller: controller,
      writer: () async {
        if (++attempts == 1) throw StateError('write failed');
        return file.future;
      },
    );
    expect(attempts, 0);
    expect(find.text(loc.dataStorageLocal), findsOneWidget);
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(find.textContaining(loc.dataExportCalendar), findsOneWidget);
    expect(find.textContaining(loc.dataExportAccounting), findsOneWidget);
    expect(find.textContaining(loc.dataExportPoints), findsNothing);
    expect(find.text(loc.memoryExportNotBackup), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, loc.exportExcel));
    await tester.pumpAndSettle();
    expect(find.text(loc.exportFailed), findsOneWidget);
    expect(find.textContaining(loc.dataExportAccounting), findsOneWidget);
    final retry = find.widgetWithText(FilledButton, loc.retry);
    await tester.tap(retry);
    await tester.tap(retry);
    await tester.pump();
    expect(attempts, 2);
    expect(find.text(loc.storageExportWorking), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    file.complete('device.xlsx');
    await tester.pumpAndSettle();
    expect(find.text(loc.exportSuccess), findsOneWidget);
    expect(find.text('device.xlsx'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('an empty result never shows a file or success', (tester) async {
    final active = ValueNotifier(true);
    final controller = ControllerFileExport();
    addTearDown(active.dispose);
    addTearDown(controller.dispose);
    await open(
      tester,
      active: active,
      controller: controller,
      storage: DataStorageLocation.cloud,
      writer: () async => null,
    );
    expect(find.text(loc.dataStorageCloud), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, loc.exportExcel));
    await tester.pumpAndSettle();
    expect(find.text(loc.storageExportEmpty), findsOneWidget);
    expect(find.text(loc.exportSuccess), findsNothing);
    expect(find.text(loc.exportFailed), findsNothing);
  });

  for (final lock in [false, true]) {
    testWidgets('late results stay hidden after closing (scope lost: $lock)', (
      tester,
    ) async {
      final active = ValueNotifier(true);
      final controller = ControllerFileExport();
      final file = Completer<String?>();
      addTearDown(active.dispose);
      addTearDown(controller.dispose);
      await open(
        tester,
        active: active,
        controller: controller,
        writer: () => file.future,
      );
      await tester.tap(find.widgetWithText(FilledButton, loc.exportExcel));
      await tester.pump();
      if (lock) {
        active.value = false;
      } else {
        await tester.tap(find.widgetWithText(TextButton, loc.close));
      }
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(controller.running, isTrue);
      file.complete('finished.xlsx');
      await tester.pumpAndSettle();
      expect(controller.running, isFalse);
      expect(find.text(loc.exportSuccess), findsNothing);
      expect(find.text('finished.xlsx'), findsNothing);
    });
  }
}
