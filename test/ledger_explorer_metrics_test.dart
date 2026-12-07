import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';

void main() {
  for (final points in [false, true]) {
    testWidgets(
      'shared totals display units and negative net (points=$points)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SizedBox.shrink(key: Key('metrics-host')),
          ),
        );
        final context = tester.element(find.byKey(const Key('metrics-host')));
        final loc = AppLocalizations.of(context)!;
        final colors = Theme.of(context).colorScheme;
        final unit = points ? loc.pointsUnit : 'TWD';
        final metrics = buildLedgerExplorerMetrics(
          context,
          points: points,
          currency: 'TWD',
          totals: (positive: 1200, negative: -1225),
        );
        expect(metrics.map((m) => m.value), [
          '1,200 $unit',
          '1,225 $unit',
          '-25 $unit',
        ]);
        expect(metrics.last.color, colors.error);
        expect(
          buildLedgerExplorerMetrics(context, points: points, totals: null),
          isEmpty,
        );
      },
    );
  }
}
