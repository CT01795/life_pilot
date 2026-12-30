import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/event/model_external_destination.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Renders text already present on the event. Opening is supplied by the
/// caller; device mode never calls external navigation.
class WidgetsEventReferenceDetails extends StatelessWidget {
  const WidgetsEventReferenceDetails({
    super.key,
    required this.city,
    required this.location,
    required this.url,
    required this.deviceOnly,
    this.onOpenMap,
    this.onOpenLink,
  });

  final String city, location;
  final String? url;
  final bool deviceOnly;
  final Future<bool> Function()? onOpenMap, onOpenLink;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final address = eventReferenceAddress(city, location);
    final link = url?.trim() ?? '';
    if (address.isEmpty && link.isEmpty) return const SizedBox.shrink();
    final scope = WidgetsRouteScope.maybeOf(context);
    bool current() =>
        context.mounted &&
        scope?.isCurrent() != false &&
        ModalRoute.of(context)?.isCurrent != false;
    Future<bool> copy(String value) async {
      await Clipboard.setData(ClipboardData(text: value));
      return true;
    }

    final host = ModelExternalDestination.link(link)?.host ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: notebookPaper(context),
          border: Border.all(color: NotebookChrome.of(context).line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (address.isNotEmpty)
              _ReferenceRow(
                key: ValueKey((0, address, deviceOnly)),
                icon: Icons.place_outlined,
                label: loc.location,
                lines: [
                  if (city.trim().isNotEmpty) city.trim(),
                  if (location.trim().isNotEmpty &&
                      location.trim() != city.trim())
                    location.trim(),
                ],
                button: deviceOnly ? loc.offlineCopyAddress : loc.openMap,
                buttonIcon: deviceOnly
                    ? Icons.copy_outlined
                    : Icons.map_outlined,
                action: deviceOnly ? () => copy(address) : onOpenMap,
                isCopy: deviceOnly,
                isCurrent: current,
              ),
            if (address.isNotEmpty && link.isNotEmpty)
              const Divider(height: 1, indent: 12, endIndent: 12),
            if (link.isNotEmpty)
              _ReferenceRow(
                key: ValueKey((1, link, deviceOnly)),
                icon: Icons.link_outlined,
                label: loc.url,
                lines: [if (host.isNotEmpty) host],
                button: deviceOnly ? loc.offlineCopyLink : loc.openEventLink,
                buttonIcon: deviceOnly
                    ? Icons.copy_outlined
                    : Icons.open_in_new,
                action: deviceOnly ? () => copy(link) : onOpenLink,
                isCopy: deviceOnly,
                isCurrent: current,
              ),
          ],
        ),
      ),
    );
  }
}

class _ReferenceRow extends StatefulWidget {
  const _ReferenceRow({
    super.key,
    required this.icon,
    required this.label,
    required this.lines,
    required this.button,
    required this.buttonIcon,
    required this.action,
    required this.isCopy,
    required this.isCurrent,
  });

  final IconData icon, buttonIcon;
  final String label, button;
  final List<String> lines;
  final Future<bool> Function()? action;
  final bool isCopy;
  final bool Function() isCurrent;

  @override
  State<_ReferenceRow> createState() => _ReferenceRowState();
}

class _ReferenceRowState extends State<_ReferenceRow> {
  bool _busy = false;
  bool? _result;
  Timer? _clearFeedback;

  Future<void> _run() async {
    final action = widget.action;
    if (_busy || action == null || !widget.isCurrent()) return;
    _clearFeedback?.cancel();
    setState(() {
      _busy = true;
      _result = null;
    });
    var success = false;
    try {
      success = await action();
    } catch (_) {
      // Keep the user in this view and show only the localized action error.
    }
    if (!mounted) return;
    final current = widget.isCurrent();
    setState(() {
      _busy = false;
      _result = current && (widget.isCopy || !success) ? success : null;
    });
    if (_result == true) {
      _clearFeedback = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _result = null);
      });
    }
  }

  @override
  void dispose() {
    _clearFeedback?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ink = DashboardNotebookTone.sage.accent(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(widget.icon, color: ink, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.label, style: theme.textTheme.labelMedium),
                for (final line in widget.lines) Text(line),
                if (widget.action != null)
                  TextButton.icon(
                    onPressed: _busy ? null : _run,
                    icon: Icon(widget.buttonIcon, size: 16),
                    label: Text(widget.button),
                  ),
                if (_result case final result?)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      result
                          ? loc.eventReferenceCopied
                          : widget.isCopy
                          ? loc.unknownError
                          : loc.externalLinkOpenFailed,
                      style: TextStyle(
                        color: result ? ink : theme.colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
