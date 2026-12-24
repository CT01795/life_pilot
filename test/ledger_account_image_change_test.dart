import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/accounting/widgets_account_image_dialog.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  final pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAAFElEQVR4AQEJAPb/AMigPP/IoDz/F4MFR42c+zAAAAAASUVORK5CYII=',
  );
  for (final action in [
    'cancel picker',
    'lock picker',
    'cancel preview',
    'lock preview',
    'invalid photo',
    'save',
    'failure',
  ]) {
    testWidgets('account cover change: $action', (tester) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final picked = Completer<XFile?>();
      var writes = 0;
      bool? changed;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  changed = await runLedgerAccountImageChange(
                    context,
                    name: 'Travel wallet',
                    scope: (changes: active, isCurrent: () => active.value),
                    pick: () => picked.future,
                    save: (image, current) async {
                      expect(current(), isTrue);
                      expect(await image.readAsBytes(), pixel);
                      writes++;
                      if (action == 'failure') throw StateError('write failed');
                    },
                  );
                },
                child: const Text('Choose cover'),
              ),
            ),
          ),
        ),
      );
      final open = tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Choose cover'))
          .onPressed!;
      if (action.endsWith('picker')) {
        open();
        if (action == 'lock picker') active.value = false;
        picked.complete(
          action == 'cancel picker' ? null : XFile.fromData(pixel),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AccountImageDialog), findsNothing);
      } else {
        final invalid = action == 'invalid photo';
        await tester.runAsync(() async {
          open();
          picked.complete(
            XFile.fromData(
              invalid ? Uint8List.fromList([1, 2, 3]) : pixel,
              name: 'cover.png',
            ),
          );
          // Engine image decoding happens outside the widget test clock.
          for (
            var i = 0;
            i < 40 &&
                changed == null &&
                find.byType(AccountImageDialog).evaluate().isEmpty;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            await tester.pump(const Duration(milliseconds: 16));
          }
        });
        await tester.pumpAndSettle();
        if (!invalid) {
          expect(find.text('Travel wallet'), findsOneWidget);
          expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
          expect(writes, 0);
          if (action == 'lock preview') {
            active.value = false;
          } else {
            await tester.tap(
              find.text(action == 'cancel preview' ? loc.cancel : loc.confirm),
            );
          }
          await tester.pumpAndSettle();
        }
        expect(find.byType(AccountImageDialog), findsNothing);
      }
      // Resume the continuation started in the real zone after the dialog pops.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(writes, ['save', 'failure'].contains(action) ? 1 : 0);
      expect(changed, action == 'save');
      expect(
        find.text(loc.accountImageChangeFailed),
        ['failure', 'invalid photo'].contains(action)
            ? findsOneWidget
            : findsNothing,
      );
    });
  }
}
