import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';

void main() {
  testWidgets(
    'the common memory editor works without an online auth provider',
    (tester) async {
      EventItem? saved;
      bool? isNewMemory;
      final existing = EventItem.fromJson(
        json: const {
          'id': 'local-memory',
          'name': 'Offline memory',
          'start_date': '2026-12-01',
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Open memory'),
                onPressed: () => Navigator.push<EventItem>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PageMemoryAdd.offline(
                      offlineOwner: 'offline@example.test',
                      existingEvent: existing,
                      saveOffline: (item, {required isNew}) async {
                        saved = item;
                        isNewMemory = isNew;
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open memory'));
      await tester.pumpAndSettle();
      final loc = AppLocalizations.of(
        tester.element(find.byType(PageMemoryAdd)),
      )!;
      expect(find.byIcon(Icons.add_photo_alternate_outlined), findsOneWidget);
      expect(find.byIcon(Icons.mic), findsNothing);
      expect(find.text('Offline memory'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Offline memory'),
        'Edited memory',
      );
      await tester.tap(find.widgetWithText(TextButton, loc.save));
      await tester.pumpAndSettle();
      expect(saved?.name, 'Edited memory');
      expect(saved?.account, 'offline@example.test');
      expect(isNewMemory, false);
      expect(find.byType(PageMemoryAdd), findsNothing);
    },
  );
}
