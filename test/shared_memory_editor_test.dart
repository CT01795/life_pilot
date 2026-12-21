import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';

class _DeviceAuth extends ControllerAuth {
  @override
  DataStorageLocation get preferredStorage => DataStorageLocation.local;

  @override
  String get currentAccount => 'device@example.test';
}

void main() {
  testWidgets(
    'signed-in device editors use the same capabilities as PIN editors',
    (tester) async {
      final auth = _DeviceAuth();
      addTearDown(auth.dispose);
      final calendar = ControllerPageCalendarAdd(
        auth: auth,
        tableName: TableNames.calendarEvents,
      );
      final memory = ControllerPageEventAdd(
        auth: auth,
        tableName: TableNames.memoryTrace,
      );
      final recommendation = ControllerPageEventAdd(
        auth: auth,
        tableName: TableNames.recommendEvents,
      );
      addTearDown(calendar.dispose);
      addTearDown(memory.dispose);
      addTearDown(recommendation.dispose);
      expect(calendar.usesDeviceStorage, isTrue);
      expect(memory.usesDeviceStorage, isTrue);
      expect(calendar.canDictate, isFalse);
      expect(memory.canDictate, isFalse);
      expect(memory.canPickMemoryImage, isTrue);
      expect(recommendation.usesDeviceStorage, isFalse);
      expect(recommendation.canDictate, isTrue);
      final draft = EventItem(id: 'device', location: 'Local address');
      expect(await calendar.prepareForSave(draft), same(draft));
      expect(await memory.prepareMemoryForSave(draft), same(draft));
      expect(draft.location, 'Local address');
      expect(draft.lat, isNull);
      await tester.pump(const Duration(seconds: 3));
    },
  );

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
