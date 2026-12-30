import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

class _Auth extends ControllerAuth {
  @override
  String? get currentAccount => 'member@example.com';

  @override
  bool get isPlus => false;

  @override
  bool get storesNewDataLocally => false;
}

class _Calendar extends ChangeNotifier implements ControllerCalendar {
  _Calendar(this.auth);
  @override
  final ControllerAuth auth;

  @override
  bool Function() captureCalendarMemoryScope() =>
      () => true;

  @override
  ControllerPageCalendarAdd createAddController({
    EventItem? existingEvent,
    EventItem? templateEvent,
    DateTime? initialDate,
  }) => ControllerPageCalendarAdd(
    auth: auth,
    tableName: TableNames.calendarEvents,
    existingEvent: existingEvent,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Memory extends ChangeNotifier implements ControllerEvent {
  _Memory(this.auth);
  @override
  final ControllerAuth auth;

  @override
  bool Function() captureDataScope() =>
      () => true;

  @override
  ControllerPageEventAdd createAddController({
    EventItem? existingEvent,
    EventItem? templateEvent,
    DateTime? initialDate,
  }) => ControllerPageEventAdd(
    auth: auth,
    tableName: TableNames.memoryTrace,
    existingEvent: existingEvent,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final calendar in [true, false]) {
    final editor = calendar ? 'calendar' : 'memory';
    for (final edit in ['unchanged', 'edited', 'reverted']) {
      testWidgets('$editor: $edit controls the discard prompt', (tester) async {
        final auth = _Auth();
        addTearDown(auth.dispose);
        final calendarController = _Calendar(auth);
        final memoryController = _Memory(auth);
        addTearDown(calendarController.dispose);
        addTearDown(memoryController.dispose);
        final existing = EventItem(id: 'existing', name: 'Original');
        await tester.pumpWidget(
          ChangeNotifierProvider<ControllerAuth>.value(
            value: auth,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => calendar
                          ? PageCalendarAdd(
                              controllerCalendar: calendarController,
                              existingEvent: existing,
                            )
                          : PageMemoryAdd(
                              controllerEvent: memoryController,
                              existingEvent: existing,
                            ),
                    ),
                  ),
                  child: const Text('Open form'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open form'));
        await tester.pumpAndSettle();
        final field = find.byType(EditableText).first;
        await tester.tap(field);
        await tester.pump();
        tester.widget<EditableText>(field).controller.selection =
            const TextSelection(baseOffset: 1, extentOffset: 3);
        if (edit != 'unchanged') await tester.enterText(field, 'Edited');
        if (edit == 'reverted') await tester.enterText(field, 'Original');
        await tester.pump();
        final loc = AppLocalizations.of(tester.element(field))!;

        await navigatorKey.currentState!.maybePop();
        await tester.pumpAndSettle();
        expect(
          find.text(loc.eventDraftLeaveTitle),
          edit == 'edited' ? findsOne : findsNothing,
        );
        if (edit != 'edited') expect(find.text('Open form'), findsOne);
      });
    }

    for (final lock in [false, true]) {
      testWidgets('$editor PIN draft preserves input or closes on lock ($lock)', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(390, 730));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final navigator = GlobalKey<NavigatorState>();
        final active = ValueNotifier(true);
        addTearDown(active.dispose);
        final original = EventItem(
          id: 'fixture',
          name: 'Original',
          city: 'Taipei',
        );
        final loc = lookupAppLocalizations(const Locale('en'));
        late BuildContext home;
        final isEditor = find.byType(
          calendar ? PageCalendarAdd : PageMemoryAdd,
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) {
                home = context;
                return TextButton(
                  onPressed: () => navigator.currentState!.push<void>(
                    MaterialPageRoute(
                      builder: (context) => WidgetsRouteScope(
                        changes: active,
                        isCurrent: () => active.value,
                        child: calendar
                            ? PageCalendarAdd.offline(
                                offlineAccount: 'local@example.test',
                                existingEvent: original,
                                loadOfflineEventsOfDay: (_) async => fail(
                                  'Leaving must not read calendar events',
                                ),
                                saveOffline: (_, {required isNew}) async => fail(
                                  'Leaving must not save the calendar draft',
                                ),
                              )
                            : PageMemoryAdd.offline(
                                offlineOwner: 'local@example.test',
                                existingEvent: original,
                                saveOffline: (_, {required isNew}) async =>
                                    fail(
                                      'Leaving must not save the memory draft',
                                    ),
                              ),
                      ),
                    ),
                  ),
                  child: const Text('Open PIN form'),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Open PIN form'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(EditableText).first, 'Edited title');
        FocusManager.instance.primaryFocus?.unfocus();
        final note = find.text(loc.eventPlaceLink);
        await tester.scrollUntilVisible(
          note,
          130,
          scrollable: find.byType(Scrollable).first,
        );
        await Scrollable.ensureVisible(tester.element(note), alignment: .4);
        await tester.pumpAndSettle();
        await tester.tap(note);
        await tester.pumpAndSettle();
        final city = find.widgetWithText(TextFormField, loc.city);
        await Scrollable.ensureVisible(tester.element(city), alignment: .4);
        await tester.pumpAndSettle();
        await tester.enterText(city, 'Edited city');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final scroll = tester
            .widget<ListView>(find.byType(ListView).first)
            .controller!;
        final offset = scroll.offset;

        Future<void> askToLeave() async {
          await navigator.currentState!.maybePop();
          await tester.pumpAndSettle();
          final dialog = find.byType(AlertDialog);
          expect(find.text(loc.eventDraftLeaveTitle), findsOneWidget);
          expect(find.text(loc.eventDraftLeaveHint), findsOneWidget);
          expect(
            find.widgetWithText(FilledButton, loc.eventDraftKeepEditing),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(TextButton, loc.eventDraftDiscard),
            findsOneWidget,
          );
          expect(
            find.descendant(of: dialog, matching: find.text(loc.save)),
            findsNothing,
          );
        }

        await askToLeave();
        if (lock) {
          showDialog<void>(
            context: home,
            builder: (_) =>
                const AlertDialog(content: Text('Sign in to continue')),
          );
          await tester.pumpAndSettle();
          active.value = false;
          await tester.pumpAndSettle();
          expect(find.text('Sign in to continue'), findsOneWidget);
          expect(
            find.text(loc.eventDraftLeaveTitle, skipOffstage: false),
            findsNothing,
          );
          expect(
            find.byType(
              calendar ? PageCalendarAdd : PageMemoryAdd,
              skipOffstage: false,
            ),
            findsNothing,
          );
        } else {
          await tester.tap(find.text(loc.eventDraftKeepEditing));
          await tester.pumpAndSettle();
          expect(isEditor, findsOneWidget);
          expect(
            tester.widget<TextFormField>(city).controller!.text,
            'Edited city',
          );
          expect(scroll.offset, offset);
          await askToLeave();
          await tester.tap(find.text(loc.eventDraftDiscard));
          await tester.pumpAndSettle();
          expect(isEditor, findsNothing);
          expect(find.text('Open PIN form'), findsOneWidget);
        }
        expect(original.name, 'Original');
        expect(original.city, 'Taipei');
      });
    }
  }
}
