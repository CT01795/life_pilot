import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';

void main() {
  testWidgets('online reference actions delegate map and link separately', (
    tester,
  ) async {
    final opened = <String>[];
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WidgetsEventReferenceActions(
            onAddress: () => opened.add('map'),
            onLink: () => opened.add('link'),
          ),
        ),
      ),
    );
    expect(find.text(loc.offlineCopyAddress), findsNothing);
    await tester.tap(find.text(loc.openMap));
    await tester.tap(find.text(loc.openEventLink));
    expect(opened, ['map', 'link']);
  });

  testWidgets(
    'offline references only send the displayed text to the clipboard',
    (tester) async {
      final copied = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final event = EventItem.fromJson(
        json: {
          'name': 'Test event',
          'location': 'Local street',
          'master_url': 'https://example.invalid/event',
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return WidgetsOfflineEventReference(
                  event: EventViewModel.buildEventViewModel(
                    event: event,
                    parentLocation: '',
                    canDelete: false,
                    loc: AppLocalizations.of(context)!,
                    tableName: TableNames.calendarEvents,
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Copy address'));
      await tester.pump();
      await tester.tap(find.text('Copy link'));
      await tester.pump();
      expect(copied, ['Local street', 'https://example.invalid/event']);
    },
  );
}
