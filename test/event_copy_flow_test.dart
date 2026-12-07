import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  group('event copy destinations', () {
    for (final destination in EventCopyDestination.values) {
      test('can copy into the same page: ${destination.name}', () {
        final destinations = availableEventCopyDestinations();
        expect(destinations, contains(destination));
        expect(destinations, hasLength(4));
        expect(() => destinations.clear(), throwsUnsupportedError);
      });
    }
  });

  test('copy template is independent and resets ownership and state', () {
    final source = EventItem(
      id: 'source',
      account: 'owner@example.com',
      name: 'Festival',
      startDate: DateTime(2026, 10, 20),
      startTime: const TimeOfDay(hour: 10, minute: 30),
      isCompleted: true,
      isApproved: true,
      isLike: true,
      pageViews: 99,
      subEvents: [EventItem(id: 'sub', name: 'Session')],
    );

    final copy = buildEventCopyTemplate(
      source,
      currentAccount: 'viewer@example.com',
    );

    expect(copy.id, isNot(source.id));
    expect(copy.account, 'viewer@example.com');
    expect(copy.name, source.name);
    expect(copy.startDate, source.startDate);
    expect(copy.startTime, source.startTime);
    expect(copy.isCompleted, isFalse);
    expect(copy.isApproved, isFalse);
    expect(copy.isLike, isNull);
    expect(copy.pageViews, 0);
    expect(copy.subEvents.single.id, isNot(source.subEvents.single.id));
    expect(copy.subEvents.single.account, 'viewer@example.com');
    final secondCopy = buildEventCopyTemplate(
      source,
      currentAccount: source.account!,
    );
    expect(secondCopy.id, isNot(source.id));
    expect(secondCopy.id, isNot(copy.id));
    expect(secondCopy.account, source.account);
    expect(source.isApproved, isTrue);
    expect(source.account, 'owner@example.com');
  });

  testWidgets('shared editor reports only the destination that saved', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final results = <EventCopyResult?>[];
    var released = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await runEventCopyFlow(
                  context: context,
                  account: 'local',
                  destinations: const [
                    EventCopyDestination.calendar,
                    EventCopyDestination.memory,
                  ],
                  isCurrent: () => true,
                  loadSource: () async => EventItem(id: 'source', name: 'Trip'),
                  editorFor: (destination, template) => (
                    builder: (editor) => Scaffold(
                      body: Column(
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(editor),
                            child: const Text('Cancel copy'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(editor, template),
                            child: const Text('Save copy'),
                          ),
                        ],
                      ),
                    ),
                    dispose: () => released++,
                  ),
                ),
              ),
              child: const Text('Start copy'),
            ),
          ),
        ),
      ),
    );
    for (final (label, button) in [
      (loc.memoryTrace, 'Cancel copy'),
      (loc.personalEvent, 'Save copy'),
      (loc.memoryTrace, 'Save copy'),
    ]) {
      await tester.tap(find.text('Start copy'));
      await tester.pumpAndSettle();
      expect(find.text(loc.recommendEvent), findsNothing);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }
    expect(results.map((result) => result?.destination), [
      null,
      EventCopyDestination.calendar,
      EventCopyDestination.memory,
    ]);
    expect(results[1]?.event.id, isNot('source'));
    expect(results[2]?.event.account, 'local');
    expect(released, 3);
  });

  testWidgets('detail stays open when the destination or editor is cancelled', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open detail'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: const Text('Original detail'),
                  actions: [
                    TextButton(
                      child: const Text('Copy from detail'),
                      onPressed: () => copyFromEventDetails(
                        dialog,
                        () => runEventCopyFlow(
                          context: dialog,
                          account: 'local',
                          destinations: const [EventCopyDestination.memory],
                          isCurrent: () => true,
                          loadSource: () async =>
                              EventItem(id: 'source', name: 'Trip'),
                          editorFor: (_, template) => (
                            builder: (editor) => Scaffold(
                              body: TextButton(
                                child: const Text('Save copy'),
                                onPressed: () =>
                                    Navigator.pop(editor, template),
                              ),
                            ),
                            dispose: null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open detail'));
    await tester.pumpAndSettle();
    for (var stage = 0; stage < 3; stage++) {
      await tester.tap(find.text('Copy from detail'));
      await tester.pumpAndSettle();
      if (stage > 0) {
        await tester.tap(find.text(loc.memoryTrace));
        await tester.pumpAndSettle();
      }
      if (stage < 2) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.text('Save copy'));
      }
      await tester.pumpAndSettle();
      expect(
        find.text('Original detail'),
        stage < 2 ? findsOneWidget : findsNothing,
      );
    }
  });
}
