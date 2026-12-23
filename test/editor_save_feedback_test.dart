import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';

void main() {
  testWidgets('retry keeps only failed follow-ups and never commits again', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var writes = 0;
    var listReads = 0;
    var reminderUpdates = 0;
    var current = true;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                writes++;
                final refresh = await editorSaveReadIssue(
                  isCurrent: () => current,
                  read: () async => ++listReads >= 3,
                );
                if (!context.mounted) return;
                await showEditorSaveFeedback(
                  context,
                  EditorSaveResult(
                    outsideFilter: true,
                    issues: Future.value([
                      ?refresh,
                      EditorSaveIssue(
                        EditorSaveIssueKind.reminder,
                        retry: () async {
                          reminderUpdates++;
                          return true;
                        },
                      ),
                    ]),
                  ),
                  isCurrent: () => current,
                );
              },
              child: const Text('Save entry'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    expect(find.textContaining(loc.editorSavedOutsideFilter), findsOneWidget);
    expect(find.textContaining(loc.editorSavedRefreshFailed), findsOneWidget);
    expect(
      find.textContaining(loc.alarmSettingsSavedDeviceNotUpdated),
      findsOneWidget,
    );
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(loc.alarmSettingsSavedDeviceNotUpdated),
      findsNothing,
    );
    expect(find.textContaining(loc.editorSavedRefreshFailed), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.retry), findsNothing);
    expect((writes, listReads, reminderUpdates), (1, 3, 1));

    ScaffoldMessenger.of(
      tester.element(find.text('Save entry')),
    ).clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    current = false;
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect((writes, listReads, reminderUpdates), (2, 4, 1));
  });
}
