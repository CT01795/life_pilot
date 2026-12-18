import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Keeps a non-modal day-read error on the originating calendar only.
class CalendarDayReadFeedback extends StatefulWidget {
  const CalendarDayReadFeedback({super.key, required this.child});

  final Widget child;

  static RouteViewScope captureSource(
    BuildContext context,
    Listenable changes,
  ) {
    final host = context
        .findAncestorStateOfType<_CalendarDayReadFeedbackState>();
    host?._clear();
    final revision = host?._routeRevision;
    final route = ModalRoute.of(context);
    return (
      changes: changes,
      isCurrent: () =>
          context.mounted &&
          route?.isCurrent != false &&
          (host == null || (host.mounted && host._routeRevision == revision)),
    );
  }

  static void show(
    BuildContext context, {
    required RouteViewScope scope,
    required VoidCallback retry,
  }) {
    context.findAncestorStateOfType<_CalendarDayReadFeedbackState>()?._show(
      scope,
      retry,
    );
  }

  @override
  State<CalendarDayReadFeedback> createState() =>
      _CalendarDayReadFeedbackState();
}

class _CalendarDayReadFeedbackState extends State<CalendarDayReadFeedback> {
  int _routeRevision = 0;
  RouteViewScope? _scope;
  VoidCallback? _retry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) {
      _routeRevision++;
      _detach();
    }
  }

  void _show(RouteViewScope scope, VoidCallback retry) {
    if (!scope.isCurrent()) return;
    _detach();
    _scope = scope;
    scope.changes.addListener(_scopeChanged);
    setState(() => _retry = retry);
  }

  void _scopeChanged() {
    if (_scope?.isCurrent() == false) _clear();
  }

  void _clear() {
    if (_retry != null) setState(_detach);
  }

  void _detach() {
    _scope?.changes.removeListener(_scopeChanged);
    _scope = null;
    _retry = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      children: [
        if (_retry != null && _scope!.isCurrent())
          Material(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              title: Text(loc.dashboardLoadFailed),
              trailing: TextButton(
                onPressed: () {
                  final retry = _scope?.isCurrent() == true ? _retry : null;
                  _clear();
                  retry?.call();
                },
                child: Text(loc.retry),
              ),
            ),
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}
