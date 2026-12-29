import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/game_public_labels.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  test('public labels are translated independently of the saved game keys', () {
    const keys = ['Mario Translation', 'Scratch', 'Scratch (Maze)'];
    for (final language in ['en', 'zh', 'ja', 'ko']) {
      final loc = lookupAppLocalizations(Locale(language));
      final labels = keys.map((key) => publicGameLabel(loc, key)).toList();
      expect(labels.toSet(), hasLength(3));
      for (var i = 0; i < keys.length; i++) {
        expect(labels[i], isNot(keys[i]));
      }
      expect(publicGameLabel(loc, 'Monomino'), 'Monomino');
    }
    expect(
      keys.map(
        (key) =>
            publicGameLabel(lookupAppLocalizations(const Locale('zh')), key),
      ),
      ['翻譯闖關', '積木指令', '積木迷宮'],
    );
  });
}
