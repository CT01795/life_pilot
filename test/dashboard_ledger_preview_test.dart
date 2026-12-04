import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_preview.dart';

void main() {
  testWidgets('retains rows on refresh but never across accounts', (
    tester,
  ) async {
    Future<void> mount(String account, Future<List<String>> future) =>
        tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: DashboardLedgerPreview<String>(
              key: ValueKey(account),
              future: future,
              builder: (_, state) =>
                  Text('${state.rows.join()}|${state.loading}|${state.failed}'),
            ),
          ),
        );
    await mount('a', Future.value(['old']));
    await tester.pump();
    expect(find.text('old|false|false'), findsOneWidget);

    final refresh = Completer<List<String>>();
    await mount('a', refresh.future);
    expect(find.text('old|true|false'), findsOneWidget);
    refresh.completeError(StateError('test failure'));
    await tester.pumpAndSettle();
    expect(find.text('old|false|true'), findsOneWidget);

    final retry = Completer<List<String>>();
    await mount('a', retry.future);
    final other = Completer<List<String>>();
    await mount('b', other.future);
    expect(find.text('|true|false'), findsOneWidget);
    retry.complete(['stale']);
    other.complete(['other']);
    await tester.pumpAndSettle();
    expect(find.text('other|false|false'), findsOneWidget);
  });
}
