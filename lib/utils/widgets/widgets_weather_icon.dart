import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class WidgetsWeatherIcon extends StatelessWidget {
  final String icon;
  final double size;

  const WidgetsWeatherIcon({super.key, required this.icon, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final symbol = switch (icon) {
      '01d' => Icons.wb_sunny_outlined,
      '01n' => Icons.nightlight_round,
      '02d' || '02n' => Icons.cloud_queue,
      '03d' || '03n' || '04d' || '04n' => Icons.cloud_outlined,
      '09d' || '09n' || '10d' || '10n' => Icons.water_drop_outlined,
      '11d' || '11n' => Icons.thunderstorm_outlined,
      '13d' || '13n' => Icons.ac_unit,
      '50d' || '50n' => Icons.foggy,
      _ => Icons.cloud_queue,
    };
    return Icon(symbol, size: size);
  }
}

class WeatherSourceAttribution extends StatelessWidget {
  const WeatherSourceAttribution({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => launchUrl(Uri.https('openweathermap.org')),
    child: const Text('OpenWeather'),
  );
}
