import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/puzzle_map/page_game_puzzle_map.dart';
import 'package:life_pilot/game/puzzle_map/puzzle_map_assets.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  @override
  String get currentAccount => 'puzzle-test@example.invalid';
}

void main() {
  for (final entry in verifiedPuzzleMaps.entries) {
    testWidgets('map ${entry.key} opens with original credits', (tester) async {
      final auth = _Auth();
      addTearDown(auth.dispose);
      await tester.runAsync(() async {
        await tester.pumpWidget(
          ChangeNotifierProvider<ControllerAuth>.value(
            value: auth,
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PageGamePuzzleMap(gameId: 'test-map', gameLevel: entry.key),
            ),
          ),
        );
        // Image decoding completes outside the fake widget-test clock.
        for (
          var i = 0;
          i < 30 &&
              find.byTooltip('Map credits and license').evaluate().isEmpty;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await tester.pump();
        }
      });
      final credits = find.byTooltip('Map credits and license');
      expect(credits, findsOneWidget);
      await tester.tap(credits);
      await tester.pumpAndSettle();
      expect(find.text(entry.value.author), findsOneWidget);
      expect(find.text('CC BY-SA 3.0'), findsOneWidget);
      expect(find.text('View original on Wikimedia Commons'), findsOneWidget);
      expect(find.text('Download adapted PNG'), findsOneWidget);
    });
  }

  test('only verified map levels can be launched', () {
    expect(isPlayableGameLevel('Puzzle Map', 1, 47), isFalse);
    expect(isPlayableGameLevel('Puzzle Map', 3, 1), isTrue);
    expect(isPlayableGameLevel('Puzzle Map', 22, 1), isTrue);
    expect(isPlayableGameLevel('Scratch', 3, 1), isFalse);
  });
}
