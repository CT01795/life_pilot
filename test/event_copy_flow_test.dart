import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event_copy.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/event/model_event_copy.dart' show EventCopyDraft;
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:provider/provider.dart';

class _DeviceAuth extends ControllerAuth {
  @override
  String get currentAccount => 'local@example.test';

  @override
  DataStorageLocation get preferredStorage => DataStorageLocation.local;

  @override
  bool get accountVerificationBlocked => false;

  @override
  bool get isVendor => false;

  final resources = <String>[];

  @override
  Future<void> refreshSubscriptionUsage({bool notify = true}) async =>
      fail('Local copy must not read full usage');

  @override
  Future<void> refreshSubscriptionResource(
    String resource, {
    bool reportFailure = false,
  }) async {
    resources.add(resource);
  }
}

class _VendorAuth extends _DeviceAuth {
  @override
  bool get isVendor => true;

  @override
  DataStorageLocation get preferredStorage => DataStorageLocation.cloud;
}

void main() {
  test('vendor copy offers only the existing recommendation sections', () {
    final auth = _VendorAuth();
    addTearDown(auth.dispose);
    expect(ControllerEventCopy(auth).destinations, [
      EventCopyDestination.recommendedEvent,
      EventCopyDestination.recommendedAttraction,
    ]);
  });

  testWidgets(
    'signed-in device copy offers only local destinations and follows the source',
    (tester) async {
      final auth = _DeviceAuth();
      final source = ValueNotifier(true);
      addTearDown(auth.dispose);
      addTearDown(source.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      var reads = 0;
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerAuth>.value(
          value: auth,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => copyEventToAnotherPage(
                    context: context,
                    event: EventItem(
                      id: 'event',
                      name: 'Train trip',
                      startDate: DateTime(2025, 4, 12),
                    ),
                    sourceScope: (
                      changes: source,
                      isCurrent: () => source.value,
                    ),
                    loadSource: () async {
                      reads++;
                      throw StateError('Source must not be read');
                    },
                  ),
                  child: const Text('Copy'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(find.text(loc.personalEvent), findsOneWidget);
      expect(find.text(loc.memoryTrace), findsOneWidget);
      expect(find.text(loc.recommendEvent), findsNothing);
      expect(find.text(loc.recommendPlaces), findsNothing);
      expect(find.text('Train trip'), findsOneWidget);
      expect(find.textContaining('Apr 12, 2025'), findsOneWidget);
      expect(find.text(loc.copyContentHint), findsOneWidget);
      source.value = false;
      await tester.pumpAndSettle();
      expect(find.text(loc.copyToPage), findsNothing);
      expect(find.text('Copy'), findsOneWidget);
      expect(reads, 0);
      expect(auth.resources, isEmpty);
      await ControllerEventCopy(
        auth,
      ).afterSave(EventCopyDestination.calendar, isCurrent: () => true).run();
      expect(auth.resources, ['calendar_events']);
    },
  );

  testWidgets('the copy menu offers every supplied destination', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final access = ValueNotifier(true);
    addTearDown(access.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => runEventCopyFlow(
                context: context,
                account: 'owner',
                preview: EventItem(id: 'event', name: 'Trip'),
                destinations: EventCopyDestination.values,
                scope: (changes: access, isCurrent: () => access.value),
                loadSource: () async => throw StateError('No copy selected'),
                editorFor: (_, _) => throw StateError('No copy selected'),
              ),
              child: const Text('Copy'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    for (final label in [
      loc.personalEvent,
      loc.memoryTrace,
      loc.recommendEvent,
      loc.recommendPlaces,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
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

    final copy = source.copyAsDraft(currentAccount: 'viewer@example.com');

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
    final secondCopy = source.copyAsDraft(currentAccount: source.account!);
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
    final access = ValueNotifier(true);
    addTearDown(access.dispose);
    final results = <EventCopyResult?>[];
    var released = 0;
    var failRead = false;
    var reads = 0;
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
                  preview: EventItem(id: 'source', name: 'Trip'),
                  destinations: const [
                    EventCopyDestination.calendar,
                    EventCopyDestination.memory,
                  ],
                  scope: (changes: access, isCurrent: () => access.value),
                  loadSource: () async {
                    reads++;
                    if (failRead) {
                      failRead = false;
                      throw StateError('source unavailable');
                    }
                    return EventItem(id: 'source', name: 'Trip');
                  },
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
      if (label == loc.personalEvent) failRead = true;
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      if (label == loc.personalEvent) {
        expect(find.text(loc.dashboardLoadFailed), findsOneWidget);
        expect(find.text(loc.personalEvent), findsNothing);
        expect(
          find.text('${loc.copyToPage} · ${loc.personalEvent}'),
          findsOneWidget,
        );
        expect(find.text('Save copy'), findsNothing);
        await tester.tap(find.text(loc.retry));
        await tester.pumpAndSettle();
      }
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
    expect(reads, 4);
  });

  testWidgets('detail stays open when the destination or editor is cancelled', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final access = ValueNotifier(true);
    addTearDown(access.dispose);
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
                          preview: EventItem(id: 'source', name: 'Trip'),
                          destinations: const [EventCopyDestination.memory],
                          scope: (
                            changes: access,
                            isCurrent: () => access.value,
                          ),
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

  for (final stage in ['picker', 'editor', 'retry']) {
    testWidgets('scope loss removes only the copy $stage', (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final access = ValueNotifier(true);
      addTearDown(access.dispose);
      final navigator = GlobalKey<NavigatorState>();
      final results = <EventCopyResult?>[];
      var loads = 0;
      var releases = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                child: const Text('Copy selection'),
                onPressed: () async => results.add(
                  await runEventCopyFlow(
                    context: context,
                    account: 'local',
                    preview: EventItem(id: 'source', name: 'Trip'),
                    destinations: const [EventCopyDestination.memory],
                    scope: (changes: access, isCurrent: () => access.value),
                    loadSource: () async {
                      loads++;
                      if (stage == 'retry') throw StateError('unavailable');
                      return EventItem(id: 'source', name: 'Private memory');
                    },
                    editorFor: (_, template) => (
                      builder: (_) => Scaffold(body: Text(template.name)),
                      dispose: () => releases++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Copy selection'));
      await tester.pumpAndSettle();
      expect(find.text(loc.copyToPage), findsOneWidget);
      if (stage != 'picker') {
        await tester.tap(find.text(loc.memoryTrace));
        await tester.pumpAndSettle();
        expect(
          find.text(
            stage == 'editor' ? 'Private memory' : loc.dashboardLoadFailed,
          ),
          findsOneWidget,
        );
      }
      navigator.currentState!.push<void>(
        DialogRoute<void>(
          context: navigator.currentContext!,
          builder: (_) => const AlertDialog(title: Text('Sign in again')),
        ),
      );
      await tester.pumpAndSettle();
      access.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Sign in again'), findsOneWidget);
      expect(results, [null]);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('Copy selection'), findsOneWidget);
      expect(find.text(loc.copyToPage), findsNothing);
      expect(find.text(loc.dashboardLoadFailed), findsNothing);
      expect(find.text('Private memory'), findsNothing);
      expect(loads, stage == 'picker' ? 0 : 1);
      expect(releases, stage == 'editor' ? 1 : 0);
    });
  }
}
