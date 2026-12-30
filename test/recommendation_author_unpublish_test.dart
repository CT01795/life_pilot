import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/event/widgets_event_card.dart';
import 'package:life_pilot/event/widgets_recommendation_unpublish.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  String owner = 'author@example.test';
  bool pin = false;
  @override
  String get currentAccount => owner;
  @override
  bool get isLoggedIn => true;
  @override
  bool get isSysAdmin => false;
  @override
  bool get accountVerificationBlocked => false;
  @override
  bool get isOfflineUnlocked => pin;
}

class _Service extends ServiceEvent {
  final pending = Completer<void>();
  final read = Completer<List<EventItem>>();
  final writes = <(String, String, String)>[];

  @override
  Future<void> unpublishOwnRecommendation({
    required String tableName,
    required String eventId,
    required String account,
  }) {
    writes.add((tableName, eventId, account));
    return pending.future;
  }

  @override
  Future<List<EventItem>?> getEvents({
    required String tableName,
    DateTime? dateS,
    DateTime? dateE,
    String? id,
    String? inputUser,
    DataStorageLocation? storageLocation,
    int? limit,
    int offset = 0,
    bool Function()? shouldContinue,
  }) => read.future;
}

void main() {
  for (final table in [
    TableNames.recommendEvents,
    TableNames.recommendPlaces,
  ]) {
    test(
      'author-only unpublish cannot be undone by a late load ($table)',
      () async {
        final auth = _Auth();
        final service = _Service();
        final event = EventItem(
          id: 'own',
          account: auth.owner,
          name: 'Own entry',
          isApproved: true,
        )..reviewedCover = true;
        final other = EventItem(
          id: 'other',
          account: 'other@example.test',
          isApproved: true,
        );
        final model = ModelEvent()..setEvents([event, other]);
        final controller = ControllerEvent(
          auth: auth,
          serviceEvent: service,
          serviceWeather: ServiceWeather(),
          tableName: table,
          toTableName: TableNames.calendarEvents,
          modelEvent: model,
        );
        addTearDown(auth.dispose);
        addTearDown(controller.dispose);
        expect(controller.canUnpublishSubmission(other), isFalse);
        expect(await controller.unpublishSubmission(other), isFalse);
        auth.pin = true;
        expect(controller.canUnpublishSubmission(event), isFalse);
        expect(await controller.unpublishSubmission(event), isFalse);
        auth.pin = false;
        // Restore the loaded page after the simulated mode transition.
        final load = controller.loadEvents();
        model.setEvents([event, other]);
        final write = controller.unpublishSubmission(event);
        expect(await controller.unpublishSubmission(event), isFalse);
        expect(service.writes, [(table, 'own', auth.owner)]);
        expect(event.isApproved, isTrue);
        service.pending.complete();
        expect(await write, isTrue);
        service.read.complete([event.copyWith(newIsApproved: true), other]);
        await load;
        expect(event.isApproved, isFalse);
        expect(event.reviewedCover, isFalse);
        expect(controller.findEventById(event.id)?.isApproved, isFalse);
        expect(controller.findEventById(other.id)?.isApproved, isTrue);
        expect(controller.canUnpublishSubmission(event), isFalse);
      },
    );
    testWidgets(
      'the published card offers the author a clear action ($table)',
      (tester) async {
        final loc = lookupAppLocalizations(const Locale('en'));
        final auth = _Auth();
        final service = _Service();
        final event = EventItem(
          id: 'own',
          account: auth.owner,
          name: 'My recommendation',
          isApproved: true,
        );
        final controller = ControllerEvent(
          auth: auth,
          serviceEvent: service,
          serviceWeather: ServiceWeather(),
          tableName: table,
          toTableName: TableNames.calendarEvents,
          modelEvent: ModelEvent()..setEvents([event]),
        );
        addTearDown(auth.dispose);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ControllerAuth>.value(value: auth),
              ChangeNotifierProvider.value(value: controller),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: WidgetsEventCard(
                  controllerEvent: controller,
                  eventViewModel: controller.buildViewModel(
                    event: event,
                    loc: loc,
                  ),
                  tableName: table,
                  onOpenMap: () {},
                  onOpenLink: () {},
                  browse: true,
                ),
              ),
            ),
          ),
        );
        final action = find.widgetWithText(
          TextButton,
          loc.recommendationAuthorUnpublish,
        );
        expect(find.text(loc.publishedSubmission), findsOneWidget);
        await tester.tap(action);
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(FilledButton, loc.recommendationAuthorUnpublish),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<TextButton>(action).onPressed, isNull);
        service.pending.complete();
        await tester.pumpAndSettle();
        expect(find.text(loc.unpublishedSubmission), findsOneWidget);
        expect(action, findsNothing);
        expect(service.writes, [(table, 'own', auth.owner)]);
      },
    );
  }

  testWidgets('author confirms a reversible visibility change, not deletion', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final loc = lookupAppLocalizations(const Locale('en'));
    var writes = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Change visibility'),
              onPressed: () => confirmRecommendationUnpublish(
                context,
                title: 'Own post',
                scope: (changes: active, isCurrent: () => active.value),
                unpublish: () async {
                  writes++;
                  return true;
                },
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('Change visibility'));
      await tester.pumpAndSettle();
      expect(find.text('Own post'), findsOneWidget);
      expect(find.text(loc.recommendationAuthorUnpublishHint), findsOneWidget);
      expect(find.text(loc.delete), findsNothing);
    }

    await open();
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    expect(writes, 0);
    await open();
    await tester.tap(
      find.widgetWithText(FilledButton, loc.recommendationAuthorUnpublish),
    );
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(find.text(loc.recommendationAuthorUnpublished), findsOneWidget);
    await open();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(writes, 1);
  });
}
