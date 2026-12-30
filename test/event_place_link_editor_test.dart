import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_place_link.dart';
import 'package:life_pilot/event/widgets_event_place_link_editor.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  test(
    'summary uses only the host and keeps the existing URI format rules',
    () {
      EventPlaceLinkSummary parse(String link) => EventPlaceLinkSummary(
        city: ' Kyoto ',
        location: 'Museum',
        link: link,
      );
      expect(
        parse('https://example.test/path?q=private').address,
        'Kyoto · Museum',
      );
      expect(
        parse('https://example.test/path?q=private').linkHost,
        'example.test',
      );
      expect(parse('mailto:hello@example.test').linkHost, isNull);
      expect(parse('mailto:hello@example.test').linkUnrecognized, isFalse);
      expect(parse('https://').linkUnrecognized, isTrue);
      expect(parse('not a link').linkUnrecognized, isTrue);
      expect(parse(' ').linkUnrecognized, isFalse);
    },
  );

  for (final memory in [false, true]) {
    testWidgets(
      'place note previews and clears only the draft (memory=$memory)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final event = EventItem(
          id: 'notes',
          name: 'Visit',
          country: 'JP',
          city: 'Kyoto',
          location: 'Museum',
          masterUrl: 'https://example.test/a-private-path',
          startDate: DateTime(2026, 12, 9),
        );
        final writes = <EventItem>[];
        var reads = 0;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<EventItem>(
                  MaterialPageRoute(
                    builder: (_) => memory
                        ? PageMemoryAdd.offline(
                            offlineOwner: 'local@example.test',
                            existingEvent: event,
                            showSavedFeedback: false,
                            saveOffline: (row, {required isNew}) async {
                              writes.add(row);
                            },
                          )
                        : PageCalendarAdd.offline(
                            offlineAccount: 'local@example.test',
                            existingEvent: event,
                            loadOfflineEventsOfDay: (_) async {
                              reads++;
                              return [];
                            },
                            saveOffline: (row, {required isNew}) async {
                              writes.add(row);
                              return const EditorSaveResult();
                            },
                          ),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open editor'));
        await tester.pumpAndSettle();
        final note = find.byType(EventPlaceLinkEditor);
        Finder within(Finder f) => find.descendant(of: note, matching: f);
        final title = within(find.text(loc.eventPlaceLink));
        final emptyTitle = within(find.text(loc.eventPlaceLinkAdd));
        await tester.scrollUntilVisible(
          title,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        Future<void> reveal(Finder finder) async {
          await Scrollable.ensureVisible(
            tester.element(finder),
            alignment: .45,
          );
          await tester.pumpAndSettle();
        }

        Future<void> tap(Finder finder) async {
          await reveal(finder);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        Future<void> enter(Finder finder, String value) async {
          await reveal(finder);
          await tester.enterText(finder, value);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
        }

        expect(within(find.text('Kyoto · Museum')), findsOneWidget);
        expect(within(find.text('example.test')), findsOneWidget);
        expect(within(find.textContaining('a-private-path')), findsNothing);
        expect(within(find.byType(TextFormField)), findsNothing);
        await tap(title);
        final city = within(find.widgetWithText(TextFormField, loc.city));
        final address = within(
          find.widgetWithText(TextFormField, loc.location),
        );
        final link = within(find.widgetWithText(TextFormField, loc.masterUrl));
        String value(Finder f) =>
            tester.widget<TextFormField>(f).controller!.text;
        await enter(link, 'https://second.test/hidden');
        expect(within(find.text('second.test')), findsOneWidget);
        await tap(within(find.text(loc.eventPlaceLinkClearAddress)));
        expect(value(city), isEmpty);
        expect(value(address), isEmpty);
        expect(value(link), 'https://second.test/hidden');
        await enter(city, 'Osaka');
        await tap(within(find.text(loc.eventPlaceLinkClearLink)));
        expect(value(city), 'Osaka');
        expect(value(link), isEmpty);
        await tap(within(find.text(loc.eventPlaceLinkClearAddress)));
        expect(emptyTitle, findsOneWidget);
        await tap(emptyTitle);
        expect(within(find.byType(TextFormField)), findsNothing);
        await tap(emptyTitle);
        const raw = 'not a recognized link';
        await enter(link, raw);
        expect(
          within(find.text(loc.eventPlaceLinkUnrecognized)),
          findsOneWidget,
        );
        expect(value(link), raw);
        expect(writes, isEmpty);
        expect(reads, 0);
        expect(event.masterUrl, 'https://example.test/a-private-path');
        expect(event.location, 'Museum');
        await tester.tap(find.widgetWithText(FilledButton, loc.save));
        await tester.pumpAndSettle();
        expect(writes.single.masterUrl, raw);
        expect(writes.single.city, isEmpty);
        expect(writes.single.location, isEmpty);
        expect(writes.single.country, 'JP');
        expect(reads, memory ? 0 : 1);
      },
    );
  }
}
