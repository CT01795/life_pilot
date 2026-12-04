import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/utils/const.dart';

void main() {
  for (final editable in [true, false]) {
    testWidgets(
      'memory detail exposes only permitted actions (editable=$editable)',
      (tester) async {
        final actions = <String>[];
        await tester.binding.setSurfaceSize(const Size(320, 720));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: Builder(
                builder: (context) => WidgetsMemoryDialog(
                  controllerEvent: null,
                  eventViewModel: EventViewModel.buildEventViewModel(
                    event: EventItem(id: 'm1', name: 'Shared view sample'),
                    parentLocation: '',
                    canDelete: editable,
                    loc: AppLocalizations.of(context)!,
                    tableName: TableNames.memoryTrace,
                  ),
                  tableName: TableNames.memoryTrace,
                  onEdit: () => actions.add('edit'),
                  onDelete: () => actions.add('delete'),
                  onCopy: () => actions.add('copy'),
                  onAccounting: () {},
                  onPoints: () {},
                ),
              ),
            ),
          ),
        );
        final loc = lookupAppLocalizations(const Locale('en'));
        if (editable) {
          await tester.tap(find.byTooltip(loc.edit));
          await tester.tap(find.byTooltip(loc.delete));
        } else {
          expect(find.byTooltip(loc.edit), findsNothing);
          expect(find.byTooltip(loc.delete), findsNothing);
        }
        await tester.tap(find.byTooltip(loc.copyContent));
        expect(actions, [
          if (editable) ...['edit', 'delete'],
          'copy',
        ]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
