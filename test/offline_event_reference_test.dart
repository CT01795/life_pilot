import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_card.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event_tracking.dart';
import 'package:life_pilot/event/widgets_event_reference_details.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/online_today_schedule_card.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class _ScheduleAuth extends ControllerAuth {
  @override
  String get currentAccount => 'schedule@example.test';

  @override
  DataStorageLocation get preferredStorage => _storage;
  var _storage = DataStorageLocation.cloud;

  void useDevice() {
    _storage = DataStorageLocation.local;
    notifyListeners();
  }
}

class _ScheduleRepository extends DashboardRepository {
  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async => [
    CalendarEvent(
      id: 'schedule',
      name: 'Test event',
      startDate: DateTime.now(),
      location: 'Local street',
      masterUrl: 'https://example.invalid/event',
    ),
  ];
}

class _Tracking extends EventTrackingService {
  int opens = 0;

  @override
  Future<bool> openEventLink({
    required String eventId,
    required String eventName,
    required String? url,
  }) async {
    opens++;
    return true;
  }
}

void main() {
  testWidgets('signed-in device schedule copies without external tracking', (
    tester,
  ) async {
    final auth = _ScheduleAuth();
    final authView = ModelAuthView(auth);
    final locale = ProviderLocale(locale: const Locale('en'));
    final dashboard = ControllerDashboard(
      repository: _ScheduleRepository(),
      localeProvider: locale,
    )..switchAccount(auth.currentAccount);
    final tracking = _Tracking();
    addTearDown(auth.dispose);
    addTearDown(authView.dispose);
    addTearDown(locale.dispose);
    addTearDown(dashboard.dispose);
    await dashboard.refreshTodaySchedule(account: auth.currentAccount);
    final loc = lookupAppLocalizations(const Locale('en'));
    final copied = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authView),
          ChangeNotifierProvider.value(value: dashboard),
          Provider<EventTrackingService>.value(value: tracking),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: OnlineTodayScheduleCard(
                isExpanded: true,
                onExpansionChanged: (_) {},
                showPoints: false,
              ),
            ),
          ),
        ),
      ),
    );
    final cloudAction = tester
        .widget<WidgetsEventReferenceActions>(
          find.byType(WidgetsEventReferenceActions),
        )
        .onLink!;
    cloudAction();
    expect(tracking.opens, 1);
    auth.useDevice();
    cloudAction();
    await tester.pumpAndSettle();
    expect(find.text(loc.openEventLink), findsNothing);
    await tester.tap(find.text(loc.offlineCopyAddress));
    await tester.pump();
    await tester.tap(find.text(loc.offlineCopyLink));
    await tester.pump();
    expect(copied, ['Local street', 'https://example.invalid/event']);
    expect(tracking.opens, 1);
  });

  testWidgets('calendar online references delegate map and link separately', (
    tester,
  ) async {
    final opened = <String>[];
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CalendarDayCard(
            event: EventItem(
              id: 'calendar',
              name: 'Test event',
              location: 'Local street',
              masterUrl: 'https://example.invalid/event',
            ),
            onOpenMap: (_) async {
              opened.add('map');
              return true;
            },
            onOpenLink: (_) async {
              opened.add('link');
              return false;
            },
          ),
        ),
      ),
    );
    expect(find.byType(WidgetsEventReferenceDetails), findsOneWidget);
    expect(find.text('example.invalid'), findsOneWidget);
    expect(find.text(loc.offlineCopyAddress), findsNothing);
    await tester.tap(find.text(loc.openMap));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.openEventLink));
    await tester.pumpAndSettle();
    expect(opened, ['map', 'link']);
    expect(find.text(loc.externalLinkOpenFailed), findsOneWidget);
    expect(find.text('Test event'), findsOneWidget);
  });

  testWidgets(
    'calendar offline references only send displayed text to the clipboard',
    (tester) async {
      final copied = <String>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final event = EventItem.fromJson(
        json: {
          'name': 'Test event',
          'city': 'Tainan',
          'location': 'Local street',
          'master_url': 'https://example.invalid/event',
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: CalendarDayCard(
              event: event,
              offline: true,
              weather: (
                changes: const AlwaysStoppedAnimation(false),
                read: ({required locationDisplay}) =>
                    fail('Must not read weather offline'),
              ),
              onOpenMap: (_) => fail('Must not open a map offline'),
              onOpenLink: (_) => fail('Must not open a link offline'),
            ),
          ),
        ),
      );
      expect(find.byType(WidgetsEventReferenceDetails), findsOneWidget);
      expect(find.text('Tainan'), findsOneWidget);
      expect(find.text('Local street'), findsOneWidget);
      expect(find.text('example.invalid'), findsOneWidget);
      expect(find.text('https://example.invalid/event'), findsNothing);
      await tester.tap(find.text('Copy address'));
      await tester.pumpAndSettle();
      expect(find.text('Copied'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
      expect(copied, ['Tainan Local street', 'https://example.invalid/event']);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Copied'), findsNothing);
    },
  );

  testWidgets('locking hides the reference and drops late copy feedback', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final reply = Completer<void>();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') await reply.future;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open day'),
              onPressed: () => showProtectedDialog<void>(
                context: context,
                scope: (changes: active, isCurrent: () => active.value),
                builder: (_) => const AlertDialog(
                  content: WidgetsEventReferenceDetails(
                    city: '',
                    location: 'Private street',
                    url: null,
                    deviceOnly: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open day'));
    await tester.pumpAndSettle();
    expect(find.text(loc.url), findsNothing);
    await tester.tap(find.text(loc.offlineCopyAddress));
    await tester.pump();
    active.value = false;
    await tester.pumpAndSettle();
    reply.complete();
    await tester.pumpAndSettle();
    expect(find.text('Private street'), findsNothing);
    expect(find.text(loc.eventReferenceCopied), findsNothing);
    expect(find.text('Open day'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
