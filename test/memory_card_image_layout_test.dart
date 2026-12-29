import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/widgets_calendar_card.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_card.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:provider/provider.dart';

class _EventController extends ChangeNotifier implements ControllerEvent {
  @override
  List<EventWeather>? getForecast({required String locationDisplay}) => null;

  @override
  EventItem? findEventById(String id) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ControllerAuth {
  @override
  bool get isSysAdmin => false;
}

void main() {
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

  test('event and memory editors preserve uploaded image proportions', () {
    final eventEditor = File(
      'lib/event/page_event_add.dart',
    ).readAsStringSync();
    final memoryEditor = File(
      'lib/memory_trace/page_memory_add.dart',
    ).readAsStringSync();

    expect(eventEditor, contains('preserveAspectRatio: true,'));
    expect(memoryEditor, contains('preserveAspectRatio: true,'));
  });
}
