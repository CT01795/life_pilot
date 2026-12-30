import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/widgets_calendar_card.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_card.dart';
import 'package:life_pilot/event/widgets_event_dialog.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/event/widgets_recommendation_detail.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:provider/provider.dart';

class _EventController extends ChangeNotifier implements ControllerEvent {
  String? openedSource;

  @override
  bool canUnpublishSubmission(EventItem event) => false;

  @override
  Future<bool> onOpenLink(
    EventViewModel event, {
    EventViewModel? source,
  }) async {
    openedSource = (source ?? event).masterUrl;
    return true;
  }

  @override
  List<EventWeather>? getForecast({required String locationDisplay}) => null;

  @override
  EventItem? findEventById(String id) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ControllerAuth {
  String viewer = 'reader@example.test';

  @override
  String get currentAccount => viewer;

  @override
  bool get isSysAdmin => false;
}

void main() {
  for (final attraction in [false, true]) {
    testWidgets(
      'recommendation detail layout and return (attraction=$attraction)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 700);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller = _EventController();
        final auth = _Auth();
        final scroll = ScrollController();
        addTearDown(controller.dispose);
        addTearDown(auth.dispose);
        addTearDown(scroll.dispose);
        final loc = lookupAppLocalizations(const Locale('en'));
        final table = attraction
            ? TableNames.recommendPlaces
            : TableNames.recommendEvents;
        final child = EventItem(
          id: 'second',
          name: 'Craft workshop',
          startDate: DateTime(2026, 12, 20),
          startTime: const TimeOfDay(hour: 11, minute: 15),
        );
        final event = EventItem(
          id: 'first',
          name: 'Weekend notebook',
          account: 'author@example.test',
          city: 'Taipei',
          location: 'Town square',
          type: 'Arts',
          description: List.filled(
            5,
            'This is part of the full description.',
          ).join('\n'),
          isApproved: true,
          masterGraphUrl: 'https://example.invalid/cover.jpg',
          masterUrl: 'https://example.invalid/source',
          startDate: DateTime(2026, 12, 20),
          startTime: const TimeOfDay(hour: 9, minute: 30),
          endTime: const TimeOfDay(hour: 16, minute: 30),
          subEvents: attraction ? [] : [child],
        )..reviewedCover = true;
        final model = EventViewModel.buildEventViewModel(
          event: event,
          parentLocation: '',
          canDelete: false,
          loc: loc,
          tableName: table,
        );
        await tester.pumpWidget(
          ChangeNotifierProvider<ControllerAuth>.value(
            value: auth,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: Builder(
                  builder: (context) => ListView(
                    controller: scroll,
                    children: [
                      const SizedBox(height: 420),
                      const Text('Taipei filter'),
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => WidgetsEventDialog(
                            controllerEvent: controller,
                            eventViewModel: model,
                            tableName: table,
                          ),
                        ),
                        child: const Text('Browse result'),
                      ),
                      const SizedBox(height: 720),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        scroll.jumpTo(300);
        await tester.pump();
        Future<void> openDetails() async {
          await tester.tap(find.text('Browse result'));
          await tester.pumpAndSettle();
        }

        await openDetails();
        expect(find.byType(WidgetsRecommendationDetail), findsOneWidget);
        final city = find.text('Taipei');
        final place = find.text('Town square');
        final description = find.text(event.description);
        expect(
          tester.getTopLeft(city).dy,
          lessThan(tester.getTopLeft(place).dy),
        );
        expect(
          tester.getTopLeft(place).dy,
          lessThan(tester.getTopLeft(description).dy),
        );
        expect(tester.widget<Text>(description).maxLines, isNull);
        expect(find.byType(WidgetsEventImage), findsNothing);
        expect(
          find.text(loc.calendarSubEvents),
          attraction ? findsNothing : findsOneWidget,
        );
        if (attraction) {
          expect(
            find.text('${loc.businessHours} · ${model.businessHours}'),
            findsOneWidget,
          );
          expect(model.businessHours, isNotEmpty);
          expect(find.text('Arts'), findsWidgets);
        } else {
          expect(
            tester.getTopLeft(find.text(model.dateRange)).dy,
            lessThan(tester.getTopLeft(city).dy),
          );
          expect(find.text(child.name), findsOneWidget);
        }
        await tester.tap(find.text(loc.recommendationOpenSource));
        expect(controller.openedSource, event.masterUrl);
        await tester.tap(find.byTooltip(loc.moreActions));
        await tester.pumpAndSettle();
        expect(find.text(loc.recommendationBlockAuthor), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(loc.close));
        await tester.pumpAndSettle();
        expect(scroll.offset, 300);
        expect(find.text('Taipei filter'), findsOneWidget);

        auth.viewer = event.account!;
        await openDetails();
        expect(find.byTooltip(loc.moreActions), findsNothing);
        expect(find.text(loc.publishedSubmission), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final table in [
    TableNames.recommendEvents,
    TableNames.recommendPlaces,
  ]) {
    testWidgets(
      '$table browse cards open details without opening their actions',
      (tester) async {
        final controller = _EventController();
        final auth = _Auth();
        addTearDown(controller.dispose);
        addTearDown(auth.dispose);
        final loc = lookupAppLocalizations(const Locale('en'));
        var details = 0;
        var favorites = 0;
        final event = EventItem(
          id: 'browse',
          name: 'Weekend notebook',
          account: 'author@example.test',
          city: 'Taipei',
          location: 'Town square',
          masterGraphUrl: 'https://example.invalid/cover.jpg',
          masterUrl: 'https://example.invalid/source',
          isApproved: true,
          isLike: true,
          startDate: DateTime(2027, 1, 1, 9),
        )..reviewedCover = true;
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ControllerEvent>.value(value: controller),
              ChangeNotifierProvider<ControllerAuth>.value(value: auth),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: 320,
                    child: WidgetsEventCard(
                      controllerEvent: controller,
                      eventViewModel: EventViewModel.buildEventViewModel(
                        event: event,
                        parentLocation: '',
                        canDelete: false,
                        loc: loc,
                        tableName: table,
                      ),
                      tableName: table,
                      browse: true,
                      showSubEvents: false,
                      onTap: () => details++,
                      onLike: () async => favorites++,
                      onOpenMap: () {},
                      onOpenLink: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(event.subEvents, isEmpty);
        expect(find.byType(WidgetsEventImage), findsNothing);
        expect(find.text(loc.clickHereToSeeMore), findsOneWidget);
        await tester.tap(find.text(event.name));
        expect(details, 1);
        final favorite = find.widgetWithText(
          FilterChip,
          loc.recommendationFavorite,
        );
        expect(tester.widget<FilterChip>(favorite).selected, isTrue);
        await tester.tap(favorite);
        await tester.pumpAndSettle();
        expect(favorites, 1);
        expect(details, 1);
        expect(find.text(loc.recommendationBlockAuthor), findsNothing);
        await tester.tap(find.byTooltip(loc.moreActions));
        await tester.pumpAndSettle();
        expect(find.text(loc.recommendationBlockAuthor), findsOneWidget);
        expect(find.text(loc.recommendationReportCopyright), findsOneWidget);
        expect(details, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('offline distinguishes missing photos and uses local thumbnails', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    const thumbnail =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jcWQAAAAASUVORK5CYII=';
    Future<void> mount(String? value, {String? local, bool omitted = false}) =>
        tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WidgetsEventImage(
              value: value,
              allowNetwork: false,
              offlineThumbnail: local,
              hasUnprojectedImage: omitted,
            ),
          ),
        );
    await mount(null);
    expect(find.text(loc.offlineImageUnavailable), findsNothing);
    await mount('https://example.com/private-photo');
    expect(find.text(loc.offlineImageUnavailable), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    await mount(null, omitted: true);
    expect(find.text(loc.offlineImageUnavailable), findsOneWidget);
    await tester.runAsync(() async {
      await mount('https://example.com/private-photo', local: thumbnail);
      final decode = tester.widget<FutureBuilder<Uint8List?>>(
        find.byType(FutureBuilder<Uint8List?>),
      );
      expect(await decode.future, isNotEmpty);
    });
    await tester.pumpAndSettle();
    expect(find.text(loc.offlineImageUnavailable), findsNothing);
    expect(tester.widget<Image>(find.byType(Image)).image, isA<ResizeImage>());
    final provider =
        tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect(provider.imageProvider, isA<MemoryImage>());
  });

  test(
    'offline memory projection marks an omitted photo without copying it',
    () {
      final photo = 'https://example.com/${List.filled(3000, 'x').join()}';
      final summary = OfflineRecordKind.memories.preview('memory', {
        'master_graph_url': photo,
      });
      expect(summary['offline_image_omitted'], isTrue);
      expect(summary, isNot(contains('master_graph_url')));
      final empty = OfflineRecordKind.memories.preview('empty', {});
      expect(empty, isNot(contains('offline_image_omitted')));
    },
  );

  testWidgets('memory image preserves its original aspect ratio', (
    tester,
  ) async {
    Future<void> expectResponsiveHeight({
      required double cardWidth,
      required double viewportHeight,
      required double expectedMaxHeight,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: Size(cardWidth, viewportHeight)),
            child: Center(
              child: SizedBox(
                width: cardWidth,
                child: const WidgetsEventImage(
                  value: 'image-data',
                  preserveAspectRatio: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<WidgetsEventImage>(find.byType(WidgetsEventImage))
            .preserveAspectRatio,
        isTrue,
      );
      final imageConstraint = tester
          .widgetList<ConstrainedBox>(
            find.descendant(
              of: find.byType(WidgetsEventImage),
              matching: find.byType(ConstrainedBox),
            ),
          )
          .firstWhere((box) => box.constraints.maxHeight == expectedMaxHeight);
      expect(imageConstraint.constraints.maxHeight, expectedMaxHeight);
    }

    await expectResponsiveHeight(
      cardWidth: 300,
      viewportHeight: 600,
      expectedMaxHeight: 300,
    );
    await expectResponsiveHeight(
      cardWidth: 400,
      viewportHeight: 1000,
      expectedMaxHeight: 500,
    );
  });

  testWidgets('original-ratio images use contain instead of cropping', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: WidgetsEventImage(
          value: 'https://example.com/image.jpg',
          preserveAspectRatio: true,
        ),
      ),
    );

    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
  });

  testWidgets('event and calendar cards preserve uploaded image proportions', (
    tester,
  ) async {
    final controller = _EventController();
    final auth = _Auth();
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    const photo =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jcWQAAAAASUVORK5CYII=';
    final loc = lookupAppLocalizations(const Locale('en'));
    EventViewModel view(
      String tableName, {
      String cover = photo,
      bool reviewed = true,
      String id = 'with-photo',
    }) => EventViewModel.buildEventViewModel(
      event: EventItem(
        id: id,
        name: 'With photo',
        masterGraphUrl: cover,
        masterUrl: 'https://example.invalid/original-event',
      )..reviewedCover = reviewed,
      parentLocation: '',
      canDelete: false,
      loc: loc,
      tableName: tableName,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ControllerEvent>.value(value: controller),
          ChangeNotifierProvider<ControllerAuth>.value(value: auth),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(
              children: [
                WidgetsEventCard(
                  controllerEvent: controller,
                  eventViewModel: view(TableNames.recommendEvents),
                  tableName: TableNames.recommendEvents,
                  onOpenMap: () {},
                  onOpenLink: () {},
                ),
                WidgetsCalendarCard(
                  eventViewModel: view(TableNames.calendarEvents),
                  onOpenMap: null,
                  onOpenLink: null,
                ),
                WidgetsEventCard(
                  key: const ValueKey('unreviewed'),
                  controllerEvent: controller,
                  eventViewModel: view(
                    TableNames.recommendEvents,
                    id: 'unreviewed',
                    reviewed: false,
                  ),
                  tableName: TableNames.recommendEvents,
                  onOpenMap: () {},
                  onOpenLink: () {},
                ),
                WidgetsEventCard(
                  key: const ValueKey('external'),
                  controllerEvent: controller,
                  eventViewModel: view(
                    TableNames.recommendPlaces,
                    id: 'external',
                    cover: 'https://example.invalid/cover.jpg',
                  ),
                  tableName: TableNames.recommendPlaces,
                  onOpenMap: () {},
                  onOpenLink: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // The uploaded image is decoded asynchronously before the contained Image.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pumpAndSettle();
    for (final key in ['unreviewed', 'external']) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(WidgetsEventImage),
        ),
        findsNothing,
      );
    }
    for (final card in [WidgetsEventCard, WidgetsCalendarCard]) {
      final image = find.descendant(
        of: find.byType(card),
        matching: find.byType(WidgetsEventImage),
      );
      final widget = tester.widget<WidgetsEventImage>(image);
      expect(widget.value, photo);
      expect(widget.preserveAspectRatio, isTrue);
      expect(
        tester
            .widget<Image>(
              find.descendant(of: image, matching: find.byType(Image)),
            )
            .fit,
        BoxFit.contain,
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('recommendation editor preserves uploaded image proportions', () {
    final eventEditor = File(
      'lib/event/page_event_add.dart',
    ).readAsStringSync();
    expect(eventEditor, contains('preserveAspectRatio: true,'));
  });
}
