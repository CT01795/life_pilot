import 'package:flutter/material.dart';
import 'package:life_pilot/utils/const.dart';

class DashboardCardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final double? trailingWidth;
  final Color? accent;

  const DashboardCardHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.trailingWidth = 160,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final titleStyle = accent == null
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

    return LayoutBuilder(
      builder: (context, constraints) {
        final titlePainter = TextPainter(
          text: TextSpan(text: title, style: titleStyle),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final desiredTitleWidth =
            (accent == null ? 24 : 36) + 8 + titlePainter.width;
        final availableTrailingWidth = trailingWidth
            ?.clamp(0, constraints.maxWidth)
            .toDouble();
        final fitsOnOneLine =
            trailing == null ||
            availableTrailingWidth == null ||
            desiredTitleWidth + 8 + availableTrailingWidth <=
                constraints.maxWidth;
        Widget titleRow() => Row(
          children: [
            if (accent == null)
              Icon(icon)
            else
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent!.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
            Gaps.w8,
            Expanded(child: Text(title, style: titleStyle)),
          ],
        );

        if (trailing == null) return titleRow();

        if (availableTrailingWidth == null) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: titleRow()),
              Gaps.w8,
              trailing!,
            ],
          );
        }

        final trailingWidget = SizedBox(
          width: availableTrailingWidth,
          child: trailing,
        );
        if (fitsOnOneLine) {
          return Row(
            children: [
              Expanded(child: titleRow()),
              Gaps.w8,
              trailingWidget,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            titleRow(),
            Gaps.h8,
            Align(alignment: Alignment.centerRight, child: trailingWidget),
          ],
        );
      },
    );
  }
}
