import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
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
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 600);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      EventItem? saved;
      bool? isNewMemory;
      var attempts = 0;
      const originalPhoto = 'https://example.invalid/private-memory.jpg';
      final existing = EventItem.fromJson(
        json: const {
          'id': 'local-memory',
          'name': 'Offline memory',
          'description': 'Keep this note',
          'location': 'Original place',
          'master_graph_url': originalPhoto,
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
                        attempts++;
                        if (attempts == 1) throw StateError('Save failed');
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
      expect(find.text('Keep this note'), findsOneWidget);
      expect(find.text(loc.offlineImageUnavailable), findsOneWidget);
      final preview = tester.widget<WidgetsEventImage>(
        find.byType(WidgetsEventImage),
      );
      expect(preview.allowNetwork, isFalse);
      expect(preview.preserveAspectRatio, isTrue);
      expect(preview.value, originalPhoto);
      expect(
        find.widgetWithText(TextFormField, 'Original place'),
        findsNothing,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Offline memory'),
        'Edited memory',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, loc.save);
      expect(tester.getBottomRight(save).dy, lessThan(350));
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(saved, isNull);
      expect(find.text('Edited memory'), findsOneWidget);
      expect(find.text('Keep this note'), findsOneWidget);
      await tester.tap(save);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(saved?.name, 'Edited memory');
      expect(saved?.account, 'offline@example.test');
      expect(saved?.masterGraphUrl, originalPhoto);
      expect(saved?.location, 'Original place');
      expect(isNewMemory, false);
      expect(find.byType(PageMemoryAdd), findsNothing);
    },
  );
}
