import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  final pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jcWQAAAAASUVORK5CYII=',
  );
  testWidgets('only one image replacement runs and failure keeps the cover', (
    tester,
  ) async {
    var replacement = Completer<void>();
    var attempts = 0;
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountImageTile(
            name: 'Wallet',
            imageBytes: pixel,
            loadImage: () async => pixel,
            changeImage: () {
              attempts++;
              return replacement.future;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final edit = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton && widget.tooltip == loc.changeAccountImage,
    );
    await tester.tap(edit);
    await tester.pump();
    expect(tester.widget<IconButton>(edit).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(attempts, 1);

    replacement.complete(); // Cancellation is a quiet no-op.
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    replacement = Completer<void>();
    await tester.tap(edit);
    await tester.pump();
    replacement.completeError(StateError('image could not be saved'));
    await tester.pumpAndSettle();
    expect(find.text(loc.unknownError), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.widget<IconButton>(edit).onPressed, isNotNull);
  });
  for (final hasThumbnail in [true, false]) {
    testWidgets('original is fetched only on preview ($hasThumbnail)', (
      tester,
    ) async {
      var originals = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AccountImageTile(
              name: 'Wallet',
              loadThumbnail: () async => hasThumbnail ? pixel : null,
              loadImage: () async {
                originals++;
                return pixel;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), hasThumbnail ? findsOneWidget : findsNothing);
      expect(originals, 0);
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(originals, 1);
    });
  }

  testWidgets('scope change closes image preview but keeps a later route', (
    tester,
  ) async {
    final changes = ValueNotifier(true);
    addTearDown(changes.dispose);
    final completion = Completer<Uint8List?>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountImageTile(
            name: 'Wallet',
            previewScope: (changes: changes, isCurrent: () => changes.value),
            loadImage: () => completion.future,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AlertDialog), findsOneWidget);
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Sign-in prompt')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    changes.value = false;
    completion.complete(pixel);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(find.text('Sign-in prompt'), findsOneWidget);
    expect(find.byType(Image, skipOffstage: false), findsNothing);
  });
}
