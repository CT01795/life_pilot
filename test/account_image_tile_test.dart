import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/controller_ledger_account_browse.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  final pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jcWQAAAAASUVORK5CYII=',
  );
  testWidgets(
    'thumbnail retry keeps the old cover and never reads the original',
    (tester) async {
      var reads = 0;
      var failRead = false;
      final loc = lookupAppLocalizations(const Locale('en'));
      Widget page(int revision) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountImageTile(
            name: 'Wallet',
            imageRevision: revision,
            loadThumbnail: () async {
              reads++;
              if (failRead) throw StateError('Thumbnail unavailable');
              return pixel;
            },
            loadImage: () async => fail('Must not read original'),
            changeImage: () async => fail('Must not resubmit image write'),
          ),
        ),
      );
      await tester.pumpWidget(page(0));
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(find.byTooltip(loc.retry), findsNothing);
      failRead = true;
      await tester.pumpWidget(page(1));
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(find.byType(Image), findsOneWidget);
      failRead = false;
      await tester.tap(find.byTooltip(loc.retry));
      await tester.pumpAndSettle();
      expect(reads, 3);
      expect(find.byTooltip(loc.retry), findsNothing);
      expect(find.byType(Image), findsOneWidget);
    },
  );

  testWidgets('a new image revision rereads just that thumbnail', (
    tester,
  ) async {
    final reads = <String>[];
    Widget page(int changed) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Row(
          children: [
            for (final (id, revision) in [('a', changed), ('b', 0)])
              AccountImageTile(
                key: ValueKey(id),
                name: id,
                imageRevision: revision,
                loadThumbnail: () async {
                  reads.add(id);
                  return pixel;
                },
                loadImage: () async =>
                    fail('Original must be read only on tap'),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(page(0));
    await tester.pumpAndSettle();
    final first = tester.state(find.byKey(const ValueKey('a')));
    expect(reads, ['a', 'b']);
    await tester.pumpWidget(page(1));
    await tester.pumpAndSettle();
    expect(reads, ['a', 'b', 'a']);
    expect(tester.state(find.byKey(const ValueKey('a'))), same(first));
    expect(find.byType(Image), findsNWidgets(2));
  });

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
            loadThumbnail: () async => pixel,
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

  testWidgets('retrying the open preview only reads the original', (
    tester,
  ) async {
    var thumbnails = 0;
    var originals = 0;
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountImageTile(
            name: 'Wallet',
            loadThumbnail: () async {
              thumbnails++;
              return null;
            },
            loadImage: () async {
              if (++originals == 1) throw StateError('Original unavailable');
              return pixel;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip(loc.retry), findsNothing);
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(find.text(loc.accountImageReadFailed), findsOneWidget);
    expect(find.text(loc.accountImageMissing), findsNothing);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(originals, 2);
    expect(thumbnails, 1);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a missing cover is not a read error', (tester) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountImageTile(
            name: 'Wallet',
            loadThumbnail: () async => null,
            loadImage: () async {
              reads++;
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reads, 0);
    await tester.tap(find.byTooltip(loc.previewAccountImage));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text(loc.accountImageMissing), findsOneWidget);
    expect(find.text(loc.retry), findsNothing);
  });

  testWidgets('preview keeps the original browse scope until filters change', (
    tester,
  ) async {
    final browse = ControllerLedgerAccountBrowse();
    final refresh = ValueNotifier(0);
    addTearDown(browse.dispose);
    addTearDown(refresh.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountImageTile(
            name: 'Wallet',
            previewScope: (
              changes: Listenable.merge([browse, refresh]),
              isCurrent: () => true,
            ),
            capturePreviewTarget: browse.capture,
            loadThumbnail: () async => null,
            loadImage: () async => pixel,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    refresh.value++;
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    browse.changed();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.byType(InkWell));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('leaving the overview closes its preview without popping home', (
    tester,
  ) async {
    final showing = ValueNotifier(true);
    addTearDown(showing.dispose);
    final original = Completer<Uint8List?>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: showing,
            builder: (_, visible, _) => visible
                ? AccountImageTile(
                    name: 'Wallet',
                    loadThumbnail: () async => null,
                    loadImage: () => original.future,
                  )
                : const Text('Home still present'),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    showing.value = false;
    await tester.pump();
    original.complete(pixel);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Home still present'), findsOneWidget);
  });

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
            loadThumbnail: () async => null,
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
