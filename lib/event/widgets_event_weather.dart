import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:life_pilot/utils/weather_localization.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_weather_icon.dart';

/// A read-only source; controllers own preloading and caching.
typedef EventForecastSource = ({
  Listenable changes,
  List<EventWeather>? Function({required String locationDisplay}) read,
});

class WidgetsEventWeather extends StatefulWidget {
  const WidgetsEventWeather({
    super.key,
    required this.source,
    required this.locationDisplay,
    required this.eventDate,
    this.scope,
  });

  final EventForecastSource source;
  final String locationDisplay;
  final DateTime eventDate;
  final RouteViewScope? scope;

  @override
  State<WidgetsEventWeather> createState() => _WidgetsEventWeatherState();
}

class _WidgetsEventWeatherState extends State<WidgetsEventWeather> {
  late List<EventWeather>? _forecast;
  late DateTime _today;

  List<EventWeather>? _read() =>
      widget.source.read(locationDisplay: widget.locationDisplay);

  void _snapshot() {
    final forecast = _read();
    _forecast = forecast == null ? null : List.unmodifiable(forecast);
    _today = DateUtils.dateOnly(DateTime.now());
  }

  void _onForecastChanged() {
    final forecast = _read();
    final today = DateUtils.dateOnly(DateTime.now());
    if (today == _today && listEquals(_forecast, forecast)) return;
    setState(() {
      _forecast = forecast == null ? null : List.unmodifiable(forecast);
      _today = today;
    });
  }

  @override
  void initState() {
    super.initState();
    _snapshot();
    widget.source.changes.addListener(_onForecastChanged);
  }

  @override
  void didUpdateWidget(covariant WidgetsEventWeather oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.source.changes, widget.source.changes)) {
      oldWidget.source.changes.removeListener(_onForecastChanged);
      widget.source.changes.addListener(_onForecastChanged);
    }
    if (oldWidget.source != widget.source ||
        oldWidget.locationDisplay != widget.locationDisplay) {
      _snapshot();
    }
  }

  @override
  void dispose() {
    widget.source.changes.removeListener(_onForecastChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final forecast = _forecast;
    if (forecast == null ||
        forecast.isEmpty ||
        widget.eventDate.isBefore(_today)) {
      return const SizedBox.shrink();
    }
    final scope = widget.scope ?? WidgetsRouteScope.maybeOf(context);
    final loc = AppLocalizations.of(context)!;
    final first = forecast.first;
    return IconButton(
      icon: _forecastIcon(context, first),
      tooltip:
          '${localizeWeatherCondition(loc, first.main)} ${first.temp.toStringAsFixed(1)}°C',
      onPressed: () => showProtectedDialog<void>(
        context: context,
        scope: scope,
        builder: (dialog) {
          final size = MediaQuery.sizeOf(dialog);
          return AlertDialog(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(loc.weatherForecast),
                const WeatherSourceAttribution(),
              ],
            ),
            content: SizedBox(
              width: size.width.clamp(0, 420).toDouble(),
              height: (forecast.length * 104.0)
                  .clamp(0, size.height * 0.6)
                  .toDouble(),
              child: ListView.builder(
                itemCount: forecast.length,
                itemBuilder: (context, index) {
                  final weather = forecast[index];
                  final temperature = weather.temp.toStringAsFixed(1);
                  final low = weather.tempMin.toStringAsFixed(1);
                  final high = weather.tempMax.toStringAsFixed(1);
                  return ListTile(
                    leading: _forecastIcon(context, weather),
                    title: Text(
                      '${DateFormat.Md(loc.localeName).add_Hm().format(weather.date)} '
                      '${localizeWeatherCondition(loc, weather.main)}',
                    ),
                    subtitle: Text(
                      [
                        '${loc.weatherTemperature}: $temperature°C',
                        if (low != temperature) '${loc.weatherMinimum}: $low°C',
                        if (high != temperature)
                          '${loc.weatherMaximum}: $high°C',
                      ].join('\n'),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(loc.close),
              ),
            ],
          );
        },
      ),
    );
  }
}

Widget _forecastIcon(BuildContext context, EventWeather weather) => Container(
  width: 42,
  height: 42,
  padding: const EdgeInsets.all(1),
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: weather.main == 'Clouds' || weather.main == 'Rain'
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : null,
  ),
  child: WidgetsWeatherIcon(icon: weather.icon),
);
