import 'package:life_pilot/event/model_external_destination.dart';

/// Presentation data derived from draft text, without opening or rewriting it.
class EventPlaceLinkSummary {
  EventPlaceLinkSummary({
    required String city,
    required String location,
    required String link,
  }) : address = [
         city.trim(),
         location.trim(),
       ].where((part) => part.isNotEmpty).toSet().join(' · '),
       hasLink = link.trim().isNotEmpty,
       _destination = ModelExternalDestination.link(link);

  final String address;
  final bool hasLink;
  final Uri? _destination;

  bool get linkUnrecognized => hasLink && _destination == null;
  String? get linkHost {
    final host = _destination?.host;
    return host == null || host.isEmpty ? null : host;
  }
}
