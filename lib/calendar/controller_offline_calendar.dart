import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerOfflineCalendar extends SafeChangeNotifier {
  ControllerOfflineCalendar(this.records);
  final ControllerOfflineRecords records;
  final grid = ModelCalendar();
  int _revision = 0;
  bool loading = false;
  Object? error;

  DateTime get month => grid.currentMonth;
  String get account => records.profile.account;

  Future<void> goTo(DateTime date) async {
    if (notifierDisposed) return;
    final revision = ++_revision;
    final month = DateTime(date.year, date.month);
    final weeks = grid.getWeeks(month);
    grid.currentMonth = month;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final rows = await records.readCalendarWindow(
        weeks.first.first,
        weeks.last.last,
      );
      if (notifierDisposed || revision != _revision) return;
      // Keep only the visible projection; account changes create a new model.
      grid.clearAll();
      grid.cacheMonthEvents(month, ModelCalendar.orderedEvents(rows));
    } catch (e) {
      if (!notifierDisposed && revision == _revision) error = e;
    } finally {
      if (!notifierDisposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  // A day from a filler week is still part of the visible month's projection.
  List<EventItem> eventsOfDay(DateTime day) => grid.getEventsOfDay(day);

  Future<void> save(EventItem event, {required bool isNew}) =>
      records.saveCalendarEvent(event, isNew: isNew);

  Future<void> complete(EventItem event, bool completed) => records.save(
    OfflineRecordKind.calendar,
    {'is_completed': completed},
    id: event.id,
  );

  Future<void> delete(EventItem event) =>
      records.delete(OfflineRecordKind.calendar, event.id);

  @override
  void dispose() {
    _revision++;
    grid.dispose();
    super.dispose();
  }
}
