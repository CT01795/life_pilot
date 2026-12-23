import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/event/widgets_event_cover_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class _PendingFile extends XFile {
  _PendingFile() : super.fromData(Uint8List(0));

  final content = Completer<Uint8List>();
  int reads = 0;

  @override
  Future<Uint8List> readAsBytes() {
    reads++;
    return content.future;
  }
}

void main() {
  testWidgets('an unreadable image never replaces a verified memory cover', (
    tester,
  ) async {
    final picker = EventCoverPicker(
      verifyImage: true,
      pick: () async => XFile.fromData(Uint8List.fromList([1, 2, 3])),
    );
    var draft = 'Original';
    late BuildContext source;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              source = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => picker.open(
        source,
        isCurrent: () => true,
        onSelected: (value) => draft = value,
      ),
    );
    await tester.pumpAndSettle();
    expect(draft, 'Original');
    expect(
      find.text(lookupAppLocalizations(const Locale('en')).unknownError),
      findsOneWidget,
    );
  });

  for (final outcome in [
    'valid',
    'locked before read',
    'locked during read',
    'failed',
    'cancelled',
  ]) {
    testWidgets('event picture selection: $outcome', (tester) async {
      var active = true;
      final file = _PendingFile();
      final selected = Completer<XFile?>();
      var picks = 0;
      final picker = EventCoverPicker(
        pick: () {
          picks++;
          return selected.future;
        },
      );
      var draft = 'Original';
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => picker.open(
                  context,
                  isCurrent: () => active,
                  onSelected: (value) => draft = value,
                ),
                child: const Text('Gallery'),
              ),
            ),
          ),
        ),
      );
      final open = tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Gallery'))
          .onPressed!;
      open();
      open();
      expect(picks, 1);
      if (outcome == 'locked before read') active = false;
      selected.complete(outcome == 'cancelled' ? null : file);
      await tester.pump();
      expect(
        file.reads,
        outcome == 'locked before read' || outcome == 'cancelled' ? 0 : 1,
      );
      if (outcome == 'locked during read') active = false;
      if (outcome == 'failed') {
        file.content.completeError(StateError('Photo unavailable'));
      } else {
        file.content.complete(Uint8List.fromList([1, 2, 3]));
      }
      await tester.pumpAndSettle();
      expect(draft, outcome == 'valid' ? 'AQID' : 'Original');
      expect(
        find.text(lookupAppLocalizations(const Locale('en')).unknownError),
        outcome == 'failed' ? findsOneWidget : findsNothing,
      );
    });
  }
}
