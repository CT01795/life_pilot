import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

/// Uses only text already available in the event; never opens a URL or a map.
class WidgetsOfflineEventReference extends StatelessWidget {
  const WidgetsOfflineEventReference({super.key, required this.event});
  final EventViewModel event;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final address = event.hasLocation
        ? [
            event.event.city.trim(),
            event.event.location.trim(),
          ].where((part) => part.isNotEmpty).join(' ')
        : '';
    final link = event.masterUrl?.trim() ?? '';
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
