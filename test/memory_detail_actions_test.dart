import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/widgets_event_read_retry.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/utils/const.dart';

void main() {
  for (final lock in [false, true]) {
    testWidgets('memory editor read keeps its row and scope (lock=$lock)', (
      tester,
    ) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final navigator = GlobalKey<NavigatorState>();
      final loc = lookupAppLocalizations(const Locale('en'));
      const id = 'memory-row';
      final reads = <String>[];
      EventItem? edited;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  edited = await readEventWithRetry(
                    context,
                    scope: (changes: active, isCurrent: () => active.value),
                    read: () async {
                      reads.add(id);
                      if (reads.length == 1) throw StateError('Read failed');
                      return EventItem(id: id, name: 'Memory');
                    },
                  );
                },
                child: const Text('Edit memory row'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit memory row'));
      await tester.pumpAndSettle();
      expect(find.text(loc.dashboardLoadFailed), findsOneWidget);
      expect(edited, isNull);
      if (lock) {
        navigator.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Sign in')),
          ),
        );
        active.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Sign in'), findsOneWidget);
        navigator.currentState!.pop();
      } else {
        await tester.tap(find.text(loc.retry));
      }
      await tester.pumpAndSettle();
      expect(find.text('Edit memory row'), findsOneWidget);
      expect(find.text(loc.retry), findsNothing);
      expect(reads, lock ? [id] : [id, id]);
      expect(edited?.id, lock ? null : id);
    });
  }

  testWidgets('cancel keeps memory details; save refreshes and closes', (
    tester,
  ) async {
    final saved = EventItem(id: 'm1', name: 'Edited');
    final updates = <EventItem>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open detail'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  actions: [
                    TextButton(
                      child: const Text('Edit memory'),
                      onPressed: () => openEventEditor(
                        dialog,
                        scope: (
                          changes: const AlwaysStoppedAnimation(true),
                          isCurrent: () => true,
                        ),
                        closeSource: () => Navigator.pop(dialog),
                        onSaved: (event) async {
                          updates.add(event);
                        },
                        builder: (editor) => Scaffold(
                          body: Column(
                            children: [
                              TextButton(
                                child: const Text('Cancel editor'),
                                onPressed: () => Navigator.pop(editor),
                              ),
                              TextButton(
                                child: const Text('Save memory'),
                                onPressed: () => Navigator.pop(editor, saved),
                              ),
                            ],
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
    await tester.tap(find.text('Edit memory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel editor'));
    await tester.pumpAndSettle();
    expect(find.text('Edit memory'), findsOneWidget);
    expect(updates, isEmpty);
    await tester.tap(find.text('Edit memory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save memory'));
    await tester.pumpAndSettle();
    expect(find.text('Open detail'), findsOneWidget);
    expect(find.text('Edit memory'), findsNothing);
    expect(updates, [saved]);
  });

  testWidgets('lazy memory detail retries within its own dialog frame', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final requests = <Completer<EventItem>>[];
    final session = ValueNotifier(true);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showMemoryDetails(
                context: context,
                scope: (changes: session, isCurrent: () => session.value),
                read: () {
                  final request = Completer<EventItem>();
                  requests.add(request);
                  return request.future;
                },
                builder: (_, event) => Text(event.name),
              ),
              child: const Text('Open memory'),
            ),
          ),
        ),
      ),
    );
    expect(requests, isEmpty);
    await tester.tap(find.text('Open memory'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(loc.memoryTrace), findsOneWidget);
    expect(find.byTooltip(loc.close), findsOneWidget);
    expect(find.text(loc.edit), findsNothing);
    requests.single.completeError(StateError('unavailable'));
    await tester.pumpAndSettle();
    expect(find.text(loc.dashboardLoadFailed), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    await tester.pump();
    expect(requests, hasLength(2));
    expect(find.text(loc.retry), findsNothing);
    requests.last.complete(EventItem(id: 'loaded', name: 'Loaded memory'));
    await tester.pumpAndSettle();
    expect(find.text('Loaded memory'), findsOneWidget);
    session.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Loaded memory'), findsNothing);
  });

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
                  offline: true,
                  eventViewModel: EventViewModel.buildEventViewModel(
                    event: EventItem(id: 'm1', name: 'Shared view sample'),
                    parentLocation: '',
                    canDelete: editable,
                    loc: AppLocalizations.of(context)!,
                    tableName: TableNames.memoryTrace,
                  ),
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
