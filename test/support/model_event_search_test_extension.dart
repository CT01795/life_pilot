import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

extension LocalizedEventSearchFixture on ModelEvent {
  List<EventItem> getFilteredEvents(AppLocalizations loc) => filterByLabels((
    free: loc.free,
    pay: loc.pay,
    outdoor: loc.outdoor,
    indoor: loc.indoor,
  ));
}
