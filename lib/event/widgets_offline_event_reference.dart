import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

String eventReferenceAddress(String? city, String? location) => [city, location]
    .whereType<String>()
    .map((part) => part.trim())
    .where((part) => part.isNotEmpty)
    .join(' ');

class WidgetsEventReferenceActions extends StatelessWidget {
  const WidgetsEventReferenceActions({
    super.key,
    this.onAddress,
    this.onLink,
    this.copy = false,
  });

  final VoidCallback? onAddress, onLink;
  final bool copy;

  @override
  Widget build(BuildContext context) {
    if (onAddress == null && onLink == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 8,
      children: [
        if (onAddress != null)
          TextButton.icon(
            onPressed: onAddress,
            icon: Icon(copy ? Icons.copy : Icons.map_outlined, size: 16),
            label: Text(copy ? loc.offlineCopyAddress : loc.openMap),
          ),
        if (onLink != null)
          TextButton.icon(
            onPressed: onLink,
            icon: Icon(copy ? Icons.link : Icons.open_in_new, size: 18),
            label: Text(copy ? loc.offlineCopyLink : loc.openEventLink),
          ),
      ],
    );
  }
}

/// Uses only text already available in the event; never opens a URL or a map.
class WidgetsOfflineEventReference extends StatelessWidget {
  WidgetsOfflineEventReference({super.key, required EventViewModel event})
    : city = event.hasLocation ? event.event.city : null,
      location = event.hasLocation ? event.event.location : null,
      url = event.masterUrl,
      isCurrent = null;

  const WidgetsOfflineEventReference.schedule({
    super.key,
    this.city,
    this.location,
    this.url,
    this.isCurrent,
  });

  final String? city, location, url;
  final bool Function()? isCurrent;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final address = eventReferenceAddress(city, location);
    final link = url?.trim() ?? '';
    Future<void> copy(String value) async {
      if (isCurrent?.call() == false) return;
      String message;
      try {
        await Clipboard.setData(ClipboardData(text: value));
        message = loc.offlineReferenceCopied;
      } catch (_) {
        message = loc.unknownError;
      }
      if (context.mounted && isCurrent?.call() != false) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(message)));
      }
    }

    return WidgetsEventReferenceActions(
      copy: true,
      onAddress: address.isEmpty ? null : () => copy(address),
      onLink: link.isEmpty ? null : () => copy(link),
    );
  }
}
