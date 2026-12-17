import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/widgets/widgets_weather_icon.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_sub_event_card.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/event/widgets_event_utils.dart';
import 'package:life_pilot/utils/weather_localization.dart';
import 'package:life_pilot/utils/model_event_weather.dart';

typedef MemoryForecastSource = ({
  Listenable changes,
  List<EventWeather>? Function({required String locationDisplay}) read,
});

class WidgetsMemoryCard extends StatelessWidget {
  final MemoryForecastSource? weather;
  final EventViewModel eventViewModel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onOpenLink;
  final ValueChanged<EventViewModel>? onOpenSubLink;
  final VoidCallback? onOpenMap;
  final bool showSubEvents;
  final bool showFullDescription;
  final bool offline;
  final bool Function()? isCurrent;

  const WidgetsMemoryCard({
    super.key,
    this.weather,
    required this.eventViewModel,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    this.onOpenSubLink,
    this.showSubEvents = true,
    this.showFullDescription = false,
    this.offline = false,
  }) : isCurrent = null;

  /// Both memory lists use the same row identity and stale-action guard.
  WidgetsMemoryCard.summary({
    required this.eventViewModel,
    required this.isCurrent,
    this.weather,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    this.onOpenMap,
    this.onOpenLink,
    this.offline = false,
  }) : onOpenSubLink = null,
       showFullDescription = false,
       showSubEvents = false,
       super(key: ValueKey(eventViewModel.id));

  @override
  Widget build(BuildContext context) {
    VoidCallback? scoped(VoidCallback? action) => action == null
        ? null
        : () {
            if (context.mounted && (isCurrent?.call() ?? true)) action();
          };
    return _WidgetsMemoryCardBody(
      weather: offline ? null : weather,
      eventViewModel: eventViewModel,
      onTap: scoped(onTap),
      onDelete: scoped(onDelete),
      onEdit: scoped(onEdit),
      onAccounting: scoped(onAccounting),
      onPoints: scoped(onPoints),
      onCopy: scoped(onCopy),
      onOpenMap: scoped(onOpenMap),
      onOpenLink: scoped(onOpenLink),
      onOpenSubLink: onOpenSubLink,
      showSubEvents: showSubEvents,
      showFullDescription: showFullDescription,
      offline: offline,
    );
  }

  static Widget _tags({
    required BuildContext context,
    required List<String>? typeList,
  }) {
    if (typeList == null) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: typeList.map((type) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            type,
            style: TextStyle(
              color: colorScheme.onPrimaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _WidgetsMemoryCardBody extends StatefulWidget {
  final MemoryForecastSource? weather;
  final EventViewModel eventViewModel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onOpenMap;
  final VoidCallback? onOpenLink;
  final ValueChanged<EventViewModel>? onOpenSubLink;
  final bool showSubEvents;
  final bool showFullDescription;
  final bool offline;

  const _WidgetsMemoryCardBody({
    required this.weather,
    required this.eventViewModel,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    required this.onOpenSubLink,
    this.showSubEvents = true,
    this.showFullDescription = false,
    required this.offline,
  });

  @override
  State<_WidgetsMemoryCardBody> createState() => _WidgetsMemoryCardBodyState();
}

class _WidgetsMemoryCardBodyState extends State<_WidgetsMemoryCardBody> {
  List<EventWeather>? _forecast;
  DateTime _weatherDay = DateTimeFormatter.dateOnly(DateTime.now());

  void _readForecast() {
    final forecast = widget.weather?.read(
      locationDisplay: widget.eventViewModel.locationDisplay,
    );
    // Snapshot membership so an in-place weather-list update is detected too.
    _forecast = forecast == null ? null : List.unmodifiable(forecast);
    _weatherDay = DateTimeFormatter.dateOnly(DateTime.now());
  }

  void _onControllerChanged() {
    final forecast = widget.weather?.read(
      locationDisplay: widget.eventViewModel.locationDisplay,
    );
    if (_weatherDay == DateTimeFormatter.dateOnly(DateTime.now()) &&
        listEquals(_forecast, forecast)) {
      return;
    }
    setState(_readForecast);
  }

  @override
  void initState() {
    super.initState();
    _readForecast();
    widget.weather?.changes.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _WidgetsMemoryCardBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.weather?.changes, widget.weather?.changes)) {
      oldWidget.weather?.changes.removeListener(_onControllerChanged);
      widget.weather?.changes.addListener(_onControllerChanged);
    }
    _readForecast();
  }

  @override
  void dispose() {
    widget.weather?.changes.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTimeFormatter.dateOnly(DateTime.now());
    final eventDate =
        widget.eventViewModel.endDate ?? widget.eventViewModel.firstEventDate;

    final forecast = _forecast;

    final showWeatherIcon =
        forecast != null && forecast.isNotEmpty && !eventDate.isBefore(now);

    final todayWeather = forecast != null && forecast.isNotEmpty
        ? forecast.first
        : null;

    final loc = AppLocalizations.of(context)!;
    Widget buildHeader() {
      return Row(
        children: [
          // 天氣 Icon
          if (showWeatherIcon && todayWeather != null)
            IconButton(
              icon: Container(
                width: 42,
                height: 42,
                decoration:
                    todayWeather.main == 'Clouds' || todayWeather.main == 'Rain'
                    ? BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      )
                    : null,
                padding: const EdgeInsets.all(1),
                child: WidgetsWeatherIcon(icon: todayWeather.icon),
              ),
              tooltip:
                  '${localizeWeatherCondition(loc, todayWeather.main)} ${todayWeather.temp.toStringAsFixed(1)}°C',
              onPressed: () async {
                if (!context.mounted) return;
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text(loc.weatherForecast),
                    content: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.6,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: forecast.map((w) {
                            String tmp =
                                '${loc.weatherTemperature}: ${w.temp.toStringAsFixed(1)}°C';
                            if (w.temp.toStringAsFixed(1) !=
                                w.tempMin.toStringAsFixed(1)) {
                              tmp =
                                  '$tmp\n${loc.weatherMinimum}: ${w.tempMin.toStringAsFixed(1)}°C';
                            }
                            if (w.temp.toStringAsFixed(1) !=
                                w.tempMax.toStringAsFixed(1)) {
                              tmp =
                                  '$tmp\n${loc.weatherMaximum}: ${w.tempMax.toStringAsFixed(1)}°C';
                            }
                            tmp = '$tmp\n';
                            return ListTile(
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration:
                                    w.main == 'Clouds' || w.main == 'Rain'
                                    ? BoxDecoration(
                                        color: Colors.grey.shade300,
                                        shape: BoxShape.circle,
                                      )
                                    : null,
                                padding: const EdgeInsets.all(1),
                                child: WidgetsWeatherIcon(icon: w.icon),
                              ),
                              title: Text(
                                '${DateFormat.Md(loc.localeName).add_Hm().format(w.date)} ${localizeWeatherCondition(loc, w.main)}',
                              ),
                              subtitle: Text(tmp),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(loc.close),
                      ),
                    ],
                  ),
                );
              },
            ),

          Gaps.w8,
          Expanded(
            child: Text(
              widget.eventViewModel.name,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                height: 1.25,
                color: colorScheme.onSurface,
              ),
              softWrap: true, // 允許換行
              overflow: TextOverflow.visible, // 文字超過不截斷
              //overflow: TextOverflow.ellipsis, // 防止文字過長
            ),
          ),
        ],
      );
    }

    Widget infoRow(IconData icon, String text, {VoidCallback? onTap}) {
      final row = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
              Gaps.w8,
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return onTap == null ? row : Tooltip(message: loc.openMap, child: row);
    }

    final actions = <Widget>[
      if (widget.onCopy != null)
        EventCardActionButton(
          icon: Icons.copy_all_outlined,
          tooltip: loc.copyContent,
          onPressed: widget.onCopy,
        ),
      if (widget.onAccounting != null)
        EventCardActionButton(
          icon: Icons.currency_exchange,
          tooltip: loc.accountRecords,
          onPressed: widget.onAccounting,
        ),
      if (widget.onPoints != null)
        EventCardActionButton(
          icon: Icons.stars_rounded,
          tooltip: loc.pointsRecord,
          onPressed: widget.onPoints,
        ),
      if (widget.eventViewModel.canDelete && widget.onEdit != null)
        EventCardActionButton(
          icon: Icons.edit_outlined,
          tooltip: loc.edit,
          onPressed: widget.onEdit,
        ),
      if (widget.eventViewModel.canDelete && widget.onDelete != null)
        EventCardActionButton(
          icon: Icons.delete,
          color: Colors.redAccent,
          tooltip: loc.delete,
          onPressed: widget.onDelete,
        ),
    ];
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(),
          Gaps.h12,
          if (widget.eventViewModel.dateRange.isNotEmpty)
            infoRow(
              Icons.calendar_month_rounded,
              widget.eventViewModel.dateRange,
            ),
          if (widget.eventViewModel.hasLocation)
            infoRow(
              Icons.place_rounded,
              widget.eventViewModel.locationDisplay,
              onTap: widget.offline ? null : widget.onOpenMap,
            ),
          if (widget.offline && widget.eventViewModel.hasLocation)
            WidgetsOfflineEventReference.schedule(
              city: widget.eventViewModel.event.city,
              location: widget.eventViewModel.event.location,
            ),
          if (widget.eventViewModel.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: WidgetsMemoryCard._tags(
                context: context,
                typeList: widget.eventViewModel.tags,
              ),
            ),
          if (widget.eventViewModel.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                widget.eventViewModel.description,
                maxLines: widget.showFullDescription ? null : 4,
                overflow: widget.showFullDescription
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ),
          if (!widget.offline &&
              widget.onOpenLink != null &&
              widget.eventViewModel.masterUrl?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: TextButton.icon(
                onPressed: widget.onOpenLink,
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(loc.clickHereToSeeMore),
              ),
            ),
          if (widget.offline &&
              widget.eventViewModel.masterUrl?.trim().isNotEmpty == true)
            WidgetsOfflineEventReference.schedule(
              url: widget.eventViewModel.masterUrl,
            ),
          if (widget.showSubEvents &&
              widget.eventViewModel.subEvents.isNotEmpty)
            Column(
              children: [
                for (final sub in widget.eventViewModel.subEvents)
                  WidgetsSubEventCard(
                    key: ValueKey(sub.id),
                    event: sub,
                    offline: widget.offline,
                    onOpenLink: widget.onOpenSubLink == null
                        ? null
                        : () => widget.onOpenSubLink!(sub),
                  ),
              ],
            ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  spacing: eventCardActionSpacing,
                  runSpacing: eventCardActionSpacing,
                  children: actions,
                ),
              ),
            ),
        ],
      ),
    );

    final container = Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      color: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      elevation: 1.5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WidgetsEventImage(
            value: widget.eventViewModel.masterGraphUrl,
            preserveAspectRatio: true,
            allowNetwork: !widget.offline,
            offlineThumbnail: widget.eventViewModel.event.offlineImageThumbnail,
            hasUnprojectedImage:
                widget.eventViewModel.event.hasUnprojectedImage,
          ),
          content,
        ],
      ),
    );

    return GestureDetector(onTap: widget.onTap, child: container);
  }
}
