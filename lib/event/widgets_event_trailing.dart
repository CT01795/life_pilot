import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/recommendation_moderation.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_event_ui.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/widgets_recommendation_materials.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

Widget widgetsEventTrailing({
  required BuildContext context,
  required ControllerAuth auth,
  required ControllerEvent controllerEvent,
  required EventItem event,
}) {
  final loc = AppLocalizations.of(context)!;
  final table = controllerEvent.fromTableName;
  final isRecommendation =
      table == TableNames.recommendEvents ||
      table == TableNames.recommendPlaces;
  return Transform.scale(
    scale: 1.2,
    child: Row(
      mainAxisSize: MainAxisSize.min, // 避免 unbounded 爆錯
      children: [
        if (!auth.isAnonymous &&
            controllerEvent.fromTableName != TableNames.memoryTrace)
          Selector<ControllerEvent, bool>(
            selector: (_, c) => c.isEventSelected(event.id),
            builder: (_, isSelected, _) {
              return Tooltip(
                message: loc.addToCalendarHint,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (value) => onMemoryCheckboxChanged(
                    context: context,
                    controller: controllerEvent,
                    value: value,
                    event: event,
                    loc: loc,
                  ),
                ),
              );
            },
          ),
        if (auth.currentAccount == event.account ||
            (isRecommendation && auth.isSysAdmin))
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: loc.edit,
            onPressed: () => onEditPressed(
              context: context,
              controller: controllerEvent,
              event: event,
            ),
          ),
        Selector<ControllerEvent, bool>(
          selector: (_, c) {
            return c.findEventById(event.id)?.isApproved ?? event.isApproved;
          },
          builder: (_, isApproved, _) {
            if (isRecommendation &&
                (!isApproved ||
                    (!event.reviewedCover &&
                        recommendationInlineCover(
                              event.masterGraphUrl,
                            )?.isNotEmpty ==
                            true)) &&
                auth.isSysAdmin) {
              return IconButton(
                icon: const Icon(Icons.task_alt),
                tooltip: loc.review,
                onPressed: () =>
                    _reviewSubmission(context, auth, controllerEvent, event),
              );
            }
            return const SizedBox.shrink();
          },
        ),
        Gaps.w24,
      ],
    ),
  );
}

Future<void> _reviewSubmission(
  BuildContext context,
  ControllerAuth auth,
  ControllerEvent controller,
  EventItem event,
) async {
  final data = controller.captureDataScope();
  final scope = inheritRouteViewScope(context, (
    changes: Listenable.merge([controller, auth]),
    isCurrent: () => data() && auth.isSysAdmin,
  ));
  await runWithSourceRouteScope(context, scope, (scope) async {
    var changed = false;
    while (context.mounted && scope.isCurrent()) {
      final loc = AppLocalizations.of(context)!;
      final detail = await readWithProtectedRetry(
        context,
        scope: scope,
        read: () => controller.readApprovalMaterials(event),
      );
      if (!context.mounted ||
          !scope.isCurrent() ||
          detail == null ||
          detail.version?.isNotEmpty != true) {
        return;
      }
      final checked = <RecommendationMaterial>{};
      final review = await showProtectedDialog<RecommendationMaterialReview>(
        context: context,
        scope: scope,
        builder: (dialog) => StatefulBuilder(
          builder: (_, setState) => AlertDialog(
            title: Text(detail.name ?? event.name),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (changed) Text(loc.recommendationReviewVersionChanged),
                  WidgetsRecommendationMaterials(
                    detail: detail,
                    checked: checked,
                    onChanged: (part, value) => setState(() {
                      value ? checked.add(part) : checked.remove(part);
                    }),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(loc.cancel),
              ),
              FilledButton(
                onPressed:
                    checked.length == RecommendationMaterial.values.length
                    ? () => Navigator.pop(
                        dialog,
                        RecommendationMaterialReview(checked),
                      )
                    : null,
                child: Text(loc.review),
              ),
            ],
          ),
        ),
      );
      if (!context.mounted || !scope.isCurrent() || review == null) return;
      try {
        await controller.approveEvent(
          event: event,
          version: detail.version!,
          review: review,
        );
        if (context.mounted && scope.isCurrent()) {
          await controller.loadEvents(force: true);
        }
        return;
      } on PostgrestException catch (error) {
        if (!context.mounted || !scope.isCurrent()) return;
        if (error.message == 'recommendation_review_version_changed') {
          changed = true;
          continue;
        }
        if (error.message == 'recommendation_report_requires_review') {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => const RecommendationModerationPage(reports: true),
            ),
          );
          if (context.mounted && scope.isCurrent()) {
            await controller.loadEvents(force: true);
          }
        } else {
          AppNavigator.showErrorBar(switch (error.message) {
            'recommendation_posting_suspended' =>
              loc.recommendationPostingSuspended,
            'recommendation_reuse_approval_required' =>
              loc.recommendationReuseApprovalRequired,
            _ => loc.recommendationModerationFailed,
          });
        }
        return;
      } catch (_) {
        if (context.mounted && scope.isCurrent()) {
          AppNavigator.showErrorBar(loc.recommendationModerationFailed);
        }
        return;
      }
    }
  });
}
