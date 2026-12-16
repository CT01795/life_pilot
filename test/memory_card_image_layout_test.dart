import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';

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

  test('event and calendar cards preserve uploaded image proportions', () {
    final eventCard = File(
      'lib/event/widgets_event_card.dart',
    ).readAsStringSync();
    final calendarCard = File(
      'lib/calendar/widgets_calendar_card.dart',
    ).readAsStringSync();

    expect(
      eventCard,
      contains(
        'value: widget.eventViewModel.masterGraphUrl,\n'
        '            preserveAspectRatio: true,',
      ),
    );
    expect(
      calendarCard,
      contains(
        'value: eventViewModel.masterGraphUrl,\n'
        '            preserveAspectRatio: true,',
      ),
    );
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
