import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

/// Uses only text already available in the event; never opens a URL or a map.
class WidgetsOfflineEventReference extends StatelessWidget {
  WidgetsOfflineEventReference({super.key, required EventViewModel event})
    : city = event.hasLocation ? event.event.city : null,
      location = event.hasLocation ? event.event.location : null,
      url = event.masterUrl;

  const WidgetsOfflineEventReference.schedule({
    super.key,
    this.city,
    this.location,
    this.url,
  });

  final String? city, location, url;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final address = [city, location]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    final link = url?.trim() ?? '';
    Future<void> copy(String value) async {
      String message;
      try {
        await Clipboard.setData(ClipboardData(text: value));
        message = loc.offlineReferenceCopied;
      } catch (_) {
        message = loc.unknownError;
      }
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(message)));
      }
    }

    if (address.isEmpty && link.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      children: [
        if (address.isNotEmpty)
          TextButton.icon(
            onPressed: () => copy(address),
            icon: const Icon(Icons.copy, size: 16),
            label: Text(loc.offlineCopyAddress),
          ),
        if (link.isNotEmpty)
          TextButton.icon(
            onPressed: () => copy(link),
            icon: const Icon(Icons.link, size: 18),
            label: Text(loc.offlineCopyLink),
          ),
      ],
    );
  }
}
