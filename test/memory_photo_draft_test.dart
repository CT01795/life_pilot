import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/controller_memory_photo_picker.dart';
import 'package:life_pilot/memory_trace/model_memory_photo_draft.dart';
import 'package:life_pilot/memory_trace/widgets_memory_photo_draft.dart';
import 'package:life_pilot/utils/const.dart';

class _GalleryFile extends XFile {
  _GalleryFile(this.load) : super.fromData(Uint8List(0));

  final Future<Uint8List> Function(int) load;
  var reads = 0;

  @override
  Future<Uint8List> readAsBytes() => load(++reads);
}

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  const widePng =
      'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAAFElEQVR4AQEJAPb/AMigPP/IoDz/F4MFR42c+zAAAAAASUVORK5CYII=';

  testWidgets('empty and unavailable photo cards do not represent deletion', (
    tester,
  ) async {
    const remote = 'https://example.invalid/photo.png';
    final photo = ValueNotifier<MemoryPhotoDraft>((
      value: null,
      offlineThumbnail: null,
      hasUnprojectedImage: false,
      allowNetwork: false,
    ));
    addTearDown(photo.dispose);
    var removals = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: photo,
            builder: (_, value, _) => MemoryPhotoDraftCard(
              photo: value,
              busy: false,
              onPick: () {},
              onRemove: () => removals++,
            ),
          ),
        ),
      ),
    );
    expect(find.text(loc.memoryNoPhoto), findsOneWidget);
    expect(find.text(loc.memoryPhotoAdd), findsOneWidget);
    photo.value = (
      value: remote,
      offlineThumbnail: null,
      hasUnprojectedImage: false,
      allowNetwork: false,
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.memoryNoPhoto), findsNothing);
    expect(find.text(loc.offlineImageUnavailable), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text(loc.memoryPhotoReplace), findsOneWidget);
    expect(removals, 0);
    expect(
      tester.widget<WidgetsEventImage>(find.byType(WidgetsEventImage)).value,
      remote,
    );
    await tester.tap(find.text(loc.memoryPhotoRemove));
    expect(removals, 1);
  });

  for (final outcome in ['confirm', 'cancel', 'lock']) {
    testWidgets(
      'retry reads the same file and preserves the draft until $outcome',
      (tester) async {
        final active = ValueNotifier(true);
        addTearDown(active.dispose);
        final file = _GalleryFile((reads) async {
          if (reads == 1) throw const FormatException('Read failure');
          return base64Decode(widePng);
        });
        var galleryOpens = 0;
        final picker = ControllerMemoryPhotoPicker(
          pick: () async {
            galleryOpens++;
            return file;
          },
          verify: (_) async {},
        );
        addTearDown(picker.dispose);
        var draft = 'original';
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => picker.choose(
                    isCurrent: () => active.value,
                    sourceVisible: () =>
                        context.mounted && ModalRoute.of(context)!.isCurrent,
                    confirm: (preview) => confirmMemoryPhotoDraft(
                      context: context,
                      scope: (changes: active, isCurrent: () => active.value),
                      preview: preview,
                    ),
                    onConfirmed: (value) => draft = value,
                    onGalleryFailure: () => fail('The gallery did not fail'),
                  ),
                  child: const Text('Open gallery'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open gallery'));
        await tester.pumpAndSettle();
        expect(find.text(loc.memoryPhotoReadFailed), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, loc.memoryPhotoUse),
              )
              .onPressed,
          isNull,
        );
        expect(file.reads, 1);
        expect(draft, 'original');
        await tester.tap(find.text(loc.retry));
        await tester.pumpAndSettle();
        expect(file.reads, 2);
        expect(galleryOpens, 1);
        expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
        expect(draft, 'original');
        if (outcome == 'lock') {
          active.value = false;
        } else {
          await tester.tap(
            find.text(outcome == 'confirm' ? loc.memoryPhotoUse : loc.cancel),
          );
        }
        await tester.pumpAndSettle();
        expect(find.text(loc.memoryPhotoPreviewTitle), findsNothing);
        expect(draft, outcome == 'confirm' ? widePng : 'original');
      },
    );
  }

  test('a gallery result returned after invalidation is not read', () async {
    final pending = Completer<XFile?>();
    final picker = ControllerMemoryPhotoPicker(pick: () => pending.future);
    addTearDown(picker.dispose);
    var active = true;
    final file = _GalleryFile((_) async => fail('Obsolete file was read'));
    final operation = picker.choose(
      isCurrent: () => active,
      sourceVisible: () => true,
      confirm: (_) async => fail('Obsolete selection was opened'),
      onConfirmed: (_) => fail('Obsolete selection changed the draft'),
      onGalleryFailure: () => fail('Unexpected gallery error'),
    );
    active = false;
    pending.complete(file);
    await operation;
    expect(file.reads, 0);
    expect(picker.opening, isFalse);
  });

  test(
    'a projection is not equivalent to an explicitly removed full photo',
    () {
      final editor = ControllerPageEventAdd(
        auth: null,
        offlineOwner: 'offline@example.test',
        tableName: TableNames.memoryTrace,
        existingEvent: EventItem(id: 'memory', hasUnprojectedImage: true),
      );
      addTearDown(editor.dispose);
      expect(editor.memoryPhotoDraft.hasPhoto, isTrue);
      expect(editor.missingOriginalMemoryPhoto, isTrue);
      editor.setMasterGraphUrl(widePng);
      expect(editor.missingOriginalMemoryPhoto, isFalse);
      editor.setMasterGraphUrl(null);
      expect(editor.missingOriginalMemoryPhoto, isTrue);
    },
  );
}
