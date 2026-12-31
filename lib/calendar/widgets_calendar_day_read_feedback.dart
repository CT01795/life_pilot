import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Keeps non-modal read feedback on the originating calendar only.
class CalendarDayReadFeedback extends StatefulWidget {
  const CalendarDayReadFeedback({super.key, required this.child});

  final Widget child;

  static bool Function() captureSource(BuildContext context) {
    final host = context
        .findAncestorStateOfType<_CalendarDayReadFeedbackState>();
    host?._clear();
    final revision = host?._routeRevision;
    final route = ModalRoute.of(context);
    return () =>
        context.mounted &&
        route?.isCurrent != false &&
        (host == null || (host.mounted && host._routeRevision == revision));
  }

  static ({VoidCallback finish, void Function(Future<void> Function()) fail})
  track(
    BuildContext context, {
    required RouteViewScope scope,
    required DateTime date,
  }) {
    final host = context
        .findAncestorStateOfType<_CalendarDayReadFeedbackState>();
    if (host == null || !scope.isCurrent()) {
      return (finish: () {}, fail: (_) {});
    }
    return host._track(scope, date);
  }

  @override
  State<CalendarDayReadFeedback> createState() =>
      _CalendarDayReadFeedbackState();
}

class _CalendarDayReadFeedbackState extends State<CalendarDayReadFeedback> {
  int _routeRevision = 0;
  RouteViewScope? _scope;
  Object? _request;
  DateTime? _date;
  Timer? _reveal;
  bool _visible = false;
  bool _busy = false;
  Future<void> Function()? _retry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) {
      _routeRevision++;
      _detach();
    }
  }

  ({VoidCallback finish, void Function(Future<void> Function()) fail}) _track(
    RouteViewScope scope,
    DateTime date,
  ) {
    _detach();
    final token = _request = Object();
    _scope = scope;
    _date = date;
    _busy = true;
    scope.changes.addListener(_scopeChanged);
    bool current() =>
        mounted && identical(_request, token) && scope.isCurrent();
    // Cached results open directly without flashing a status row.
    _reveal = Timer(const Duration(milliseconds: 120), () {
      if (current()) setState(() => _visible = true);
    });
    return (
      finish: () {
        if (mounted && identical(_request, token)) _clear();
      },
      fail: (retry) {
        if (!current()) return;
        _reveal?.cancel();
        setState(() {
          _busy = false;
          _visible = true;
          _retry = retry;
        });
      },
    );
  }

  void _retryRead() {
    final retry = _retry;
    if (retry == null || _busy || _scope?.isCurrent() != true) return;
    setState(() => _busy = true);
    unawaited(retry());
  }

  void _scopeChanged() {
    if (_scope?.isCurrent() == false) _clear();
  }

  void _clear() {
    if (_visible) {
      setState(_detach);
    } else {
      _detach();
    }
  }

  void _detach() {
    _scope?.changes.removeListener(_scopeChanged);
    _reveal?.cancel();
    _reveal = null;
    _scope = null;
    _retry = null;
    _request = null;
    _date = null;
    _visible = _busy = false;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final failed = _retry != null;
    final ink = failed
        ? DashboardNotebookTone.honey.accent(context)
        : chrome.ink;
    return Column(
      children: [
        if (_date case final date? when _visible && _scope?.isCurrent() == true)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Semantics(
              liveRegion: true,
              child: Material(
                color: failed
                    ? DashboardNotebookTone.honey.paperTint(context)
                    : notebookPaper(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: chrome.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_note_outlined, size: 18, color: ink),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          failed
                              ? loc.calendarDayReadFailed(
                                  MaterialLocalizations.of(
                                    context,
                                  ).formatMediumDate(date),
                                )
                              : loc.calendarDayReading(
                                  MaterialLocalizations.of(
                                    context,
                                  ).formatMediumDate(date),
                                ),
                          style: TextStyle(color: ink),
                        ),
                      ),
                      if (failed)
                        TextButton.icon(
                          onPressed: _busy ? null : _retryRead,
                          icon: _busy
                              ? _progress(loc, ink)
                              : const Icon(Icons.refresh, size: 16),
                          label: Text(loc.retry),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: _progress(loc, ink),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Expanded(child: widget.child),
      ],
    );
  }

  Widget _progress(AppLocalizations loc, Color ink) => SizedBox.square(
    dimension: 16,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: ink,
      semanticsLabel: loc.loading,
    ),
  );
}
