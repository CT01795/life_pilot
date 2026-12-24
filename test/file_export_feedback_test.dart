import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_toolbar.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/widgets/widgets_export_feedback.dart';

void main() {
  testWidgets(
    'leaving settings does not display the completed export on home',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final export = ControllerFileExport();
      addTearDown(export.dispose);
      final file = Completer<String?>();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (settings) => Scaffold(
                      body: TextButton(
                        onPressed: () => runExportWithRouteFeedback(
                          settings,
                          isCurrent: () => true,
                          export: () => export.run(() => file.future),
                        ),
                        child: const Text('Start export'),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open settings'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start export'));
      await tester.pump();
      expect(export.running, isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      file.complete('device.xlsx');
      await tester.pumpAndSettle();
      expect(export.running, isFalse);
      expect(find.textContaining(loc.exportSuccess), findsNothing);
      expect(find.text('Open settings'), findsOneWidget);
    },
  );

  testWidgets('memory toolbar shows busy and does not start a second export', (
    tester,
  ) async {
    final export = ControllerFileExport();
    addTearDown(export.dispose);
    final loc = lookupAppLocalizations(const Locale('en'));
    final file = Completer<String?>();
    late Future<FileExportResult> attempt;
    var writes = 0;
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: WidgetsMemoryToolbar(
            onAdd: () {},
            canAdd: true,
            onSearch: () {},
            onRefresh: () async {
              refreshes++;
            },
            isRefreshing: false,
            showMap: false,
            onToggleMap: () {},
            onExport: () {
              attempt = export.run(() {
                writes++;
                return file.future;
              });
            },
            exportState: export,
          ),
        ),
      ),
    );
    expect(find.text(loc.memoryTrace), findsNothing);
    expect(find.byTooltip(loc.search), findsOneWidget);
    expect(find.byTooltip(loc.eventAdd), findsOneWidget);
    final menu = find.byTooltip(loc.moreActions);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.eventRefresh));
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.exportExcel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(export.running, isTrue);
    expect(find.byTooltip(loc.exportInProgress), findsOneWidget);
    await tester.tap(menu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final busy = find.text(loc.exportInProgress);
    expect(busy, findsOneWidget);
    final item = tester.widget<PopupMenuItem<VoidCallback>>(
      find.ancestor(
        of: busy,
        matching: find.byType(PopupMenuItem<VoidCallback>),
      ),
    );
    expect(item.enabled, isFalse);
    final duplicate = await export.run(() async {
      writes++;
      return 'duplicate';
    });
    expect(duplicate.status, FileExportStatus.busy);
    file.complete('memories.xlsx');
    expect(fileExportMessage(loc, await attempt), contains('memories.xlsx'));
    expect(writes, 1);
    expect(export.running, isFalse);
    expect((await export.run(() async => null)).status, FileExportStatus.empty);
  });
}
