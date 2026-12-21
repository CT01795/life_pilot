import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event_copy.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;

class ControllerEventCopy {
  ControllerEventCopy(this._auth)
    : _deviceOnly = _auth.preferredStorage == DataStorageLocation.local;

  final ControllerAuth _auth;
  final bool _deviceOnly;

  static const deviceDestinations = [
    EventCopyDestination.calendar,
    EventCopyDestination.memory,
  ];

  List<EventCopyDestination> get destinations =>
      _deviceOnly ? deviceDestinations : EventCopyDestination.values;

  Future<void> afterSave(
    EventCopyDestination destination, {
    ControllerEvent? source,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) return;
    if (destination != EventCopyDestination.calendar &&
        source != null &&
        destination.tableName == source.fromTableName &&
        !source.notifierDisposed) {
      if (destination == EventCopyDestination.memory) {
        await source.refreshMemory();
      } else {
        await source.loadEvents(force: true);
      }
    }
    if (!isCurrent()) return;
    if (!_deviceOnly) {
      await _auth.refreshSubscriptionUsage();
    } else if (destination == EventCopyDestination.calendar) {
      // Memory creation already refreshes its own local count in its controller.
      await _auth.refreshSubscriptionResource(destination.tableName);
    }
  }
}
