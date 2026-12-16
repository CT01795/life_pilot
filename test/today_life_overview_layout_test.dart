import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';

void main() {
  testWidgets('home overview fits a narrow phone with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(240, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: TodayLifeOverviewCard(
                overview: (
                  events: [],
                  scheduleReady: false,
                  scheduleLoading: true,
                  accounting: (
                    hasAccount: false,
                    ready: false,
                    loading: true,
                    total: null,
                  ),
                  points: (
                    hasAccount: false,
                    ready: false,
                    loading: true,
                    total: null,
                  ),
                  currency: '',
                ),
                showPoints: true,
                onSchedulePressed: _noop,
                onAccountingPressed: _noop,
                onPointsPressed: _noop,
                onAccountingQuickAdd: _noop,
                onPointsQuickAdd: _noop,
                onDiscoverEvents: _noop,
                onDiscoverPlaces: _noop,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(3));
    expect(find.text('0'), findsNothing);
  });
}

void _noop() {}
