import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/feedback/controller_feedback_admin.dart';
import 'package:life_pilot/feedback/service_feedback.dart';
import 'package:life_pilot/feedback/model_feedback_page.dart';
import 'package:life_pilot/feedback/widgets_feedback_image_loader.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';

class PageFeedbackAdmin extends StatelessWidget {
  const PageFeedbackAdmin({super.key, this.service, this.pageLoader});
  final ServiceFeedback? service;

  /// Optional paged loader; injected services use the same paging contract.
  final FeedbackPageLoader? pageLoader;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ControllerAuth>();
    final loc = AppLocalizations.of(context)!;

    if (!auth.isSysAdmin &&
        !context.read<ControllerPageMain>().canAccess(PageType.feedbackAdmin)) {
      return Scaffold(body: Center(child: Text(loc.accessDenied)));
    }

    final service = this.service ?? ServiceFeedback();
    return ChangeNotifierProvider(
      create: (_) => ControllerFeedbackAdmin(
        service,
        auth,
        pageLoader: pageLoader ?? service.loadFeedbackPage,
      )..loadFeedback(),
      child: Consumer<ControllerFeedbackAdmin>(
        builder: (context, controller, _) {
          final visibleFeedback = controller.visibleFeedback;
          return Scaffold(
            body: controller.isLoading && controller.feedbackList.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : controller.loadError != null &&
                      controller.feedbackList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off_outlined, size: 48),
                        Gaps.h8,
                        Text(loc.dashboardLoadFailed),
                        Gaps.h8,
                        OutlinedButton.icon(
                          onPressed: controller.loadFeedback,
                          icon: const Icon(Icons.refresh),
                          label: AdaptiveButtonLabel(loc.retry),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: visibleFeedback.length + 1 + 1,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              if (controller.loadError != null)
                                WidgetsLoadError(
                                  onRetry: controller.loadFeedback,
                                ),
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  for (final entry in {
                                    'in_progress': loc.statusInProgress,
                                    'pending': loc.statusPending,
                                    'completed': loc.statusCompleted,
                                  }.entries)
                                    FilterChip(
                                      label: Text(entry.value),
                                      selected: controller.selectedStatuses
                                          .contains(entry.key),
                                      onSelected: (_) =>
                                          controller.toggleStatus(entry.key),
                                    ),
                                  IconButton(
                                    tooltip: loc.refreshList,
                                    onPressed: controller.refresh,
                                    icon: const Icon(Icons.refresh),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }
                      index--;
                      if (index == visibleFeedback.length) {
                        return WidgetsLoadMore(
                          hasMore: controller.hasMore,
                          loading: controller.isLoadingMore,
                          count: visibleFeedback.length,
                          error: controller.loadMoreError,
                          scope: (
                            auth.currentAccount,
                            (controller.selectedStatuses.toList()..sort()).join(
                              ',',
                            ),
                          ),
                          onLoadMore: controller.loadMore,
                        );
                      }
                      final feedback = visibleFeedback[index];
                      return Selector<ControllerFeedbackAdmin, (String, bool)>(
                        selector: (_, c) => (
                          feedback.status,
                          c.isUpdating(feedback.id) ||
                              c.isLoading ||
                              c.isLoadingMore,
                        ),
                        builder: (context, state, child) {
                          final statusDropdown = DropdownButton<String>(
                            isExpanded: true,
                            value: feedback.status,
                            items: [
                              DropdownMenuItem(
                                value: 'in_progress',
                                child: Text(loc.statusInProgress),
                              ),
                              DropdownMenuItem(
                                value: 'pending',
                                child: Text(loc.statusPending),
                              ),
                              DropdownMenuItem(
                                value: 'completed',
                                child: Text(loc.statusCompleted),
                              ),
                            ],
                            onChanged: state.$2
                                ? null
                                : (status) async {
                                    if (status != null) {
                                      final result = await controller
                                          .updateStatus(
                                            feedback,
                                            status,
                                            auth.currentAccount ??
                                                AuthConstants.guest,
                                          );
                                      if (context.mounted && result == false) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(loc.unknownError),
                                          ),
                                        );
                                      }
                                    }
                                  },
                          );
                          final compact =
                              MediaQuery.sizeOf(context).width < 520;
                          return ListTile(
                            title: Text(
                              feedback.subject,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: compact
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        feedback.content,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Gaps.h4,
                                      SizedBox(
                                        width: 180,
                                        child: statusDropdown,
                                      ),
                                    ],
                                  )
                                : Text(
                                    feedback.content,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            trailing: compact
                                ? null
                                : SizedBox(width: 180, child: statusDropdown),
                            onTap: () async {
                              try {
                                await controller.loadContent(feedback);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(loc.dashboardLoadFailed),
                                    ),
                                  );
                                }
                                return;
                              }
                              if (!context.mounted) return;
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: Text(
                                    feedback.subject,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  content: SingleChildScrollView(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(feedback.content),
                                        Gaps.h8,
                                        WidgetsFeedbackImageLoader(
                                          controller: controller,
                                          feedback: feedback,
                                        ),
                                        Gaps.h8,
                                        if (feedback.isOk == true)
                                          Text(
                                            loc.feedbackProcessedBy(
                                              feedback.dealBy ?? '',
                                              parseStringValue(feedback.dealAt),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text(loc.close),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
