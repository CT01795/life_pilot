import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/memory_trace/controller_memory_opening.dart';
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
      final opening = ControllerMemoryOpening();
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
                onPressed: () => opening.run(
                  isCurrent: () => active.value,
                  open: () async {
                    final scope = (
                      changes: active,
                      isCurrent: () => active.value,
                    );
                    edited = await readWithProtectedRetry(
                      context,
                      scope: scope,
                      read: () async {
                        reads.add(id);
                        if (reads.length == 1) throw StateError('Read failed');
                        return EventItem(id: id, name: 'Memory');
                      },
                    );
                    if (edited != null) {
                      await openEventEditor(
                        context,
                        scope: scope,
                        builder: (_) =>
                            const Scaffold(body: Text('Draft editor')),
                      );
                    }
                  },
                ),
                child: const Text('Edit memory row'),
              ),
            ),
          ),
        ),
      );
      final open = tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Edit memory row'),
          )
          .onPressed!;
      open();
      open();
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
        await tester.pumpAndSettle();
        expect(find.text('Draft editor'), findsOneWidget);
        open();
        expect(reads, [id, id]);
        navigator.currentState!.pop();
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
    final opening = ControllerMemoryOpening();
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
                opening: opening,
                scope: (changes: session, isCurrent: () => session.value),
                preview: EventViewModel.buildEventViewModel(
                  event: EventItem(
                    id: 'preview',
                    name: 'Preview heading',
                    city: 'Tainan',
                    startDate: DateTime(2025, 4, 12),
                  ),
                  parentLocation: '',
                  canDelete: false,
                  loc: loc,
                  tableName: TableNames.memoryTrace,
                ),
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
    final open = tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Open memory'))
        .onPressed!;
    open();
    open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(loc.memoryTrace), findsOneWidget);
    expect(find.byTooltip(loc.close), findsOneWidget);
    expect(find.text(loc.edit), findsNothing);
    requests.single.completeError(StateError('unavailable'));
    await tester.pumpAndSettle();
    expect(find.text(loc.dashboardLoadFailed), findsOneWidget);
    expect(find.text('Preview heading'), findsOneWidget);
    expect(find.text('Tainan'), findsOneWidget);
    final retry = tester
        .widget<TextButton>(find.widgetWithText(TextButton, loc.retry))
        .onPressed!;
    retry();
    retry();
    await tester.pump();
    expect(requests, hasLength(2));
    expect(find.text(loc.retry), findsNothing);
    requests.last.complete(EventItem(id: 'loaded', name: 'Loaded memory'));
    await tester.pumpAndSettle();
    expect(find.text('Loaded memory'), findsOneWidget);
    session.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Loaded memory'), findsNothing);
    session.value = true;
    open();
    await tester.pump();
    expect(requests, hasLength(3));
    requests.last.complete(EventItem(id: 'next', name: 'Next memory'));
    await tester.pumpAndSettle();
    expect(find.text('Next memory'), findsOneWidget);
  });

  testWidgets('offline story shows the full text before references', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    for (final externalPhoto in [false, true]) {
      final event = EventItem(
        id: 'story',
        name: 'Afternoon walk',
        city: 'Tainan',
        location: '12 Garden Lane',
        description: 'We stayed until the last light.',
        startDate: DateTime(2025, 4, 12),
        masterGraphUrl: externalPhoto ? 'https://example.test/photo.png' : null,
        masterUrl: 'https://example.test/story',
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: WidgetsMemoryDialog(
              offline: true,
              eventViewModel: EventViewModel.buildEventViewModel(
                event: event,
                parentLocation: '',
                canDelete: false,
                loc: loc,
                tableName: TableNames.memoryTrace,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final photoStatus = find.text(
        externalPhoto ? loc.offlineImageUnavailable : loc.memoryNoPhoto,
      );
      final description = find.byType(SelectableText);
      expect(
        tester.widget<SelectableText>(description).data,
        event.description,
      );
      expect(
        tester.getTopLeft(find.text(event.name)).dy,
        lessThan(tester.getTopLeft(find.text(event.city).first).dy),
      );
      expect(
        tester.getTopLeft(find.text(event.city).first).dy,
        lessThan(tester.getTopLeft(photoStatus).dy),
      );
      expect(
        tester.getTopLeft(photoStatus).dy,
        lessThan(tester.getTopLeft(description).dy),
      );
      expect(
        tester.getTopLeft(description).dy,
        lessThan(tester.getTopLeft(find.text(event.location)).dy),
      );
      expect(find.text(loc.offlineCopyLink), findsOneWidget);
      expect(find.text(event.city), findsNWidgets(2));
      expect(find.text('example.test'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(find.byTooltip(loc.moreActions), findsNothing);
    }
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
        expect(find.text(loc.copyContent), findsNothing);
        for (final label in [
          if (editable) ...[loc.edit, loc.delete],
          loc.copyContent,
        ]) {
          await tester.tap(find.byTooltip(loc.moreActions));
          await tester.pumpAndSettle();
          expect(find.text(loc.edit), editable ? findsOneWidget : findsNothing);
          expect(
            find.text(loc.delete),
            editable ? findsOneWidget : findsNothing,
          );
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(actions, [
          if (editable) ...['edit', 'delete'],
          'copy',
        ]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
