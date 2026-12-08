import 'package:flutter/material.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/utils/const.dart';

void revealDashboardSection(
  GlobalKey key, {
  required bool Function() isCurrent,
}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!isCurrent()) return;
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0.08,
    );
  });
}

/// Shared presentation; callers supply their own data and refresh actions.
class DashboardBody extends StatelessWidget {
  const DashboardBody({
    super.key,
    required this.onRefresh,
    this.scrollKey,
    this.sections = const [],
    this.loading = false,
    this.failed = false,
  });

  final Future<void> Function() onRefresh;
  final PageStorageKey<Object>? scrollKey;
  final List<Widget> sections;
  final bool loading;
  final bool failed;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      key: scrollKey,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: Insets.all12,
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (failed)
                  DashboardLoadFailure(onRetry: onRefresh)
                else if (loading)
                  const Center(child: CircularProgressIndicator())
                else
                  for (var i = 0; i < sections.length; i++) ...[
                    if (i > 0) Gaps.h16,
                    sections[i],
                  ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
