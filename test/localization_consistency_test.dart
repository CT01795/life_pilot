import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

Map<String, dynamic> _arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((key) => !key.startsWith('@')).toSet();

Set<String> _parameters(String message) => RegExp(
  r'\{\s*([A-Za-z_]\w*)\s*[,}]',
).allMatches(message).map((match) => match.group(1)!).toSet();

void main() {
  final template = _arb('en');
  final keys = _messageKeys(template);

  for (final language in ['en', 'zh', 'ja', 'ko']) {
    test('$language has complete messages and matching parameters', () {
      final arb = _arb(language);
      expect(_messageKeys(arb), keys, reason: '$language message keys');
      for (final key in keys) {
        final message = arb[key];
        expect(message, isA<String>(), reason: '$language.$key');
        expect(
          (message as String).trim(),
          isNotEmpty,
          reason: '$language.$key is empty',
        );
        expect(
          _parameters(message),
          _parameters(template[key] as String),
          reason: '$language.$key parameters',
        );
        final metadata = arb['@$key'];
        final expectedMetadata = template['@$key'];
        if (metadata is Map && metadata['placeholders'] is Map) {
          final placeholders = metadata['placeholders'] as Map;
          final expected = expectedMetadata is Map
              ? expectedMetadata['placeholders'] as Map? ?? const {}
              : const {};
          expect(
            placeholders.keys.toSet(),
            expected.keys.toSet(),
            reason: '$language.$key placeholder metadata',
          );
          for (final parameter in placeholders.keys) {
            expect(
              placeholders[parameter]['type'] ?? 'String',
              expected[parameter]['type'] ?? 'String',
              reason: '$language.$key.$parameter type',
            );
          }
        }
      }
    });
  }

  test('generated exit score messages are localized in all four languages', () {
    const expected = {
      'en': 'Round score: 12',
      'zh': '本局分數：12',
      'ja': '今回のスコア：12',
      'ko': '이번 판 점수: 12',
    };
    for (final entry in expected.entries) {
      final localizations = lookupAppLocalizations(Locale(entry.key));
      expect(
        localizations.gameExitRoundScore(12),
        entry.value,
        reason: entry.key,
      );
    }
  });
}
