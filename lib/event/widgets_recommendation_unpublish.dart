import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared confirmation; callers only offer it where a write is authorized.
Future<void> confirmRecommendationUnpublish(
  BuildContext context, {
  required String title,
  required RouteViewScope scope,
  required Future<bool> Function() unpublish,
}) async {
  await runWithSourceRouteScope(context, scope, (scope) async {
    final confirmed = await showProtectedDialog<bool>(
      context: context,
      scope: scope,
      builder: (dialog) {
        final loc = AppLocalizations.of(dialog)!;
        final tone = DashboardNotebookTone.clay;
        return AlertDialog(
          scrollable: true,
          backgroundColor: notebookPaper(dialog),
          icon: Icon(Icons.visibility_off_outlined, color: tone.accent(dialog)),
          title: Text(loc.recommendationAuthorUnpublish),
          content: SizedBox(
            width: 400,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title.trim().isNotEmpty)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tone.paperTint(dialog),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        title,
                        style: Theme.of(dialog).textTheme.titleMedium,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(loc.recommendationAuthorUnpublishHint),
              ],
            ),
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tone.accent(dialog),
                foregroundColor: notebookPaper(dialog),
              ),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.recommendationAuthorUnpublish),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted || !scope.isCurrent()) return;
    final loc = AppLocalizations.of(context)!;
    String? feedback;
    try {
      if (await unpublish()) feedback = loc.recommendationAuthorUnpublished;
    } catch (_) {
      feedback = loc.recommendationAuthorUnpublishFailed;
    }
    if (feedback == null || !context.mounted || !scope.isCurrent()) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(feedback)));
  });
}
