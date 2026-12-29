import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_recommendation_review.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/repository_recommendation_review.dart';
import 'package:life_pilot/event/widgets_recommendation_materials.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class PageRecommendationReview extends StatefulWidget {
  const PageRecommendationReview({
    super.key,
    required this.scope,
    required this.repository,
  });

  final RouteViewScope scope;
  final RepositoryRecommendationReview repository;

  @override
  State<PageRecommendationReview> createState() =>
      _PageRecommendationReviewState();
}

enum _Decision { keep, publish, suspend, restore }

typedef _ReviewDecision = ({
  _Decision decision,
  RecommendationMaterialReview review,
});

class _PageRecommendationReviewState extends State<PageRecommendationReview> {
  late final ControllerRecommendationReview _controller;

  @override
  void initState() {
    super.initState();
    _controller = ControllerRecommendationReview(
      widget.repository,
      widget.scope.isCurrent,
    );
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _reason(AppLocalizations loc, RecommendationReport row) =>
      row.reason == 'copyright'
      ? loc.recommendationReportCopyright
      : loc.recommendationReportInappropriate;

  String _metadata(BuildContext context, RecommendationReport row) {
    final loc = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    final local = row.reportedAt.toLocal();
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final kind = row.isEvent ? loc.recommendEvent : loc.recommendPlaces;
    return '$kind · ${material.formatShortDate(local)} $time';
  }

  void _message(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _review(RecommendationReport report) => runWithSourceRouteScope(
    context,
    widget.scope,
    (scope) async {
      var versionChanged = false;
      while (mounted && scope.isCurrent()) {
        final loaded = await readWithProtectedRetry(
          context,
          scope: scope,
          read: () async => (detail: await _controller.read(report)),
        );
        if (!mounted || !scope.isCurrent() || loaded == null) return;
        final detail = loaded.detail;
        final decision = await _confirm(report, detail, scope, versionChanged);
        if (!mounted || !scope.isCurrent() || decision == null) return;

        final result = switch (decision.decision) {
          _Decision.keep => await _controller.keepUnpublished(report),
          _Decision.publish => await _controller.publish(
            report,
            detail!,
            decision.review,
          ),
          _Decision.suspend || _Decision.restore => await _suspend(
            report,
            detail!.authorId!,
            decision.decision == _Decision.suspend,
            scope,
          ),
        };
        if (!mounted || !scope.isCurrent()) return;
        final loc = AppLocalizations.of(context)!;
        if (result == RecommendationReviewResult.versionChanged) {
          _message(loc.recommendationReviewVersionChanged);
          versionChanged = true;
          continue; // Read again, but never replay the publishing request.
        }
        if (result == RecommendationReviewResult.reuseRequired) {
          _message(loc.recommendationReuseApprovalRequired);
        } else if (result == RecommendationReviewResult.failed ||
            result == RecommendationReviewResult.unavailable) {
          _message(loc.recommendationModerationFailed);
        }
        return;
      }
    },
  );

  Future<RecommendationReviewResult> _suspend(
    RecommendationReport report,
    String author,
    bool suspended,
    RouteViewScope scope,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final label = suspended
        ? loc.recommendationSuspendPosting
        : loc.recommendationRestorePosting;
    final confirmed = await showProtectedDialog<bool>(
      context: context,
      scope: scope,
      builder: (dialog) => AlertDialog(
        title: Text(label),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (!mounted || !scope.isCurrent() || confirmed != true) {
      return RecommendationReviewResult.obsolete;
    }
    return _controller.setSuspension(report, author, suspended);
  }

  Future<_ReviewDecision?> _confirm(
    RecommendationReport report,
    RecommendationReportDetail? detail,
    RouteViewScope scope,
    bool versionChanged,
  ) {
    final loc = AppLocalizations.of(context)!;
    final checked = <RecommendationMaterial>{};
    return showProtectedDialog<_ReviewDecision>(
      context: context,
      scope: scope,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setState) {
          void choose(_Decision decision) => Navigator.pop(dialog, (
            decision: decision,
            review: RecommendationMaterialReview(checked),
          ));
          return AlertDialog(
            title: Text(detail?.name ?? report.label),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (versionChanged)
                    Text(loc.recommendationReviewVersionChanged),
                  Text(_metadata(context, report)),
                  Text(_reason(loc, report)),
                  if (detail != null)
                    WidgetsRecommendationMaterials(
                      detail: detail,
                      checked: checked,
                      onChanged: (part, value) => setState(() {
                        value ? checked.add(part) : checked.remove(part);
                      }),
                    ),
                  if (detail != null && detail.authorId != null)
                    OutlinedButton(
                      onPressed: () => choose(
                        detail.suspended
                            ? _Decision.restore
                            : _Decision.suspend,
                      ),
                      child: Text(
                        detail.suspended
                            ? loc.recommendationRestorePosting
                            : loc.recommendationSuspendPosting,
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(loc.close),
              ),
              TextButton(
                onPressed: () => choose(_Decision.keep),
                child: Text(loc.recommendationKeepUnpublished),
              ),
              if (detail != null &&
                  !detail.suspended &&
                  detail.version?.isNotEmpty == true)
                FilledButton(
                  onPressed:
                      checked.length == RecommendationMaterial.values.length
                      ? () => choose(_Decision.publish)
                      : null,
                  child: Text(loc.recommendationRepublish),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return WidgetsRouteScope(
      changes: widget.scope.changes,
      isCurrent: widget.scope.isCurrent,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: Text(loc.recommendationReports),
            actions: [
              IconButton(
                tooltip: loc.refreshList,
                onPressed: _controller.loading || _controller.working
                    ? null
                    : () => _controller.load(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: _buildQueue(context, loc),
        ),
      ),
    );
  }

  Widget _buildQueue(BuildContext context, AppLocalizations loc) {
    if (!_controller.loaded) {
      return Center(
        child: _controller.loadFailed
            ? TextButton(
                onPressed: () => _controller.load(),
                child: Text(loc.retry),
              )
            : const CircularProgressIndicator(),
      );
    }
    final rows = _controller.rows;
    return Column(
      children: [
        if (_controller.loading || _controller.working)
          const LinearProgressIndicator(),
        if (_controller.loadFailed)
          TextButton(
            onPressed: () => _controller.load(),
            child: Text(loc.retry),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length + 1,
            itemBuilder: (context, index) {
              if (index == rows.length) {
                if (_controller.hasMore) {
                  return Center(
                    child: TextButton(
                      onPressed: _controller.loading || _controller.working
                          ? null
                          : () => _controller.load(more: true),
                      child: Text(
                        _controller.appendFailed
                            ? loc.retry
                            : loc.recommendationReviewLoadMore,
                      ),
                    ),
                  );
                }
                return rows.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(child: Text(loc.noInfoAvailable)),
                      )
                    : const SizedBox.shrink();
              }
              final row = rows[index];
              return ListTile(
                key: ValueKey(row.id),
                leading: Icon(
                  row.isEvent ? Icons.event_outlined : Icons.place_outlined,
                ),
                title: Text(row.label),
                subtitle: Text(
                  '${_metadata(context, row)}\n${_reason(loc, row)}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: _controller.loading || _controller.working
                    ? null
                    : () => _review(row),
              );
            },
          ),
        ),
      ],
    );
  }
}
