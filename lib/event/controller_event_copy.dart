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

  List<EventCopyDestination> get destinations {
    if (_auth.isVendor) {
      // Vendor navigation has no personal calendar or memories.
      return _deviceOnly
          ? const []
          : const [
              EventCopyDestination.recommendedEvent,
              EventCopyDestination.recommendedAttraction,
            ];
    }
    return _deviceOnly
        ? localEventCopyDestinations((_) => true)
        : EventCopyDestination.values;
  }

  EventCopyRefresh afterSave(
    EventCopyDestination destination, {
    ControllerEvent? source,
    required bool Function() isCurrent,
  }) => EventCopyRefresh(isCurrent, [
    if (destination != EventCopyDestination.calendar &&
        source != null &&
        destination.tableName == source.fromTableName)
      () async {
        if (source.notifierDisposed) return;
        await source.loadEvents(force: true);
        if (source.hasLoadEventsError) {
          throw StateError('Copy list refresh failed');
        }
      },
    if (!_deviceOnly)
      () async {
        await _auth.refreshSubscriptionUsage();
        if (_auth.subscription.status == 'verification_unavailable') {
          throw StateError('Copy usage refresh failed');
        }
      }
    else if (destination == EventCopyDestination.calendar)
      () => _auth.refreshSubscriptionResource(
        destination.tableName,
        reportFailure: true,
      ),
  ]);
}
