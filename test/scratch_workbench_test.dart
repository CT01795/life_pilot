import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_scratch_workbench.dart';
import 'package:life_pilot/game/widgets_scratch_workbench.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets('draft remains mounted; clearing requires confirmation', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final sent = <Map<String, dynamic>>[];
    final controller = ControllerScratchWorkbench<int>(execute: (_) async {});
    addTearDown(controller.dispose);
    controller.messages.attach(sent.add);
    controller.messages.markReady();
    final editorKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ScratchWorkbench<int>(
            controller: controller,
            editor: TextField(key: editorKey),
            board: const SizedBox.expand(),
          ),
        ),
      ),
    );
    expect(find.text(loc.scratchToolbox), findsOneWidget);
    expect(find.text(loc.scratchDraft), findsOneWidget);
    await tester.enterText(find.byKey(editorKey), 'draft');
    await tester.tap(find.text(loc.scratchBackToBoard));
    await tester.pumpAndSettle();
    expect(find.byKey(editorKey), findsNothing);
    await tester.tap(find.text(loc.blocklyEditor));
    await tester.pumpAndSettle();
    expect(find.text('draft'), findsOneWidget);
    final clear = find.byTooltip(loc.scratchClearDraft);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    expect(sent, isEmpty);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, loc.clear));
    await tester.pumpAndSettle();
    expect(sent, [
      {'type': 'clear_workspace'},
    ]);
  });

  test('bridging and execution share one in-flight run', () async {
    final ran = <List<int>>[];
    final sent = <Map<String, dynamic>>[];
    final gate = Completer<void>();
    final controller = ControllerScratchWorkbench<int>(
      execute: (items) async {
        ran.add(items);
        await gate.future;
      },
    );
    addTearDown(controller.dispose);
    controller.messages.attach(sent.add);
    controller.messages.markReady();
    controller.tryRun(isCurrent: () => true);
    controller.tryRun(isCurrent: () => true);
    expect(controller.status, ScratchRunStatus.preparing);
    expect(sent, hasLength(1));
    expect(
      controller.messages.completeRequest(sent.single['requestId']),
      isTrue,
    );
    final run = controller.acceptCommands([1, 2]);
    await controller.acceptCommands([3]);
    controller.tryRun(isCurrent: () => true);
    controller.clearDraft(isCurrent: () => true);
    expect(controller.status, ScratchRunStatus.running);
    expect(sent, hasLength(1));
    expect(ran, [
      [1, 2],
    ]);
    gate.complete();
    await run;
    expect(controller.status, ScratchRunStatus.idle);
  });

  test('an expired bridge reply cannot launch an abandoned round', () async {
    var runs = 0;
    final sent = <Map<String, dynamic>>[];
    final controller = ControllerScratchWorkbench<int>(
      responseTimeout: Duration.zero,
      execute: (_) async => runs++,
    );
    addTearDown(controller.dispose);
    controller.messages.attach(sent.add);
    controller.messages.markReady();
    controller.tryRun(isCurrent: () => true);
    await Future<void>.delayed(Duration.zero);
    expect(controller.status, ScratchRunStatus.failed);
    expect(
      controller.messages.completeRequest(sent.single['requestId']),
      isFalse,
    );
    await controller.acceptCommands([1]);
    expect(runs, 0);
  });
}
