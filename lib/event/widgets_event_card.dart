// lib/views/widgets/event/event_card_widgets.dart

import 'package:life_pilot/event/recommendation_moderation.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/widgets_event_utils.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/widgets/widgets_weather_icon.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_sub_card.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/event/widgets_recommendation_detail.dart';
import 'package:life_pilot/event/widgets_recommendation_unpublish.dart';
import 'package:life_pilot/utils/weather_localization.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class WidgetsEventCard extends StatelessWidget {
  final ControllerEvent controllerEvent;
  final EventViewModel eventViewModel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final Future<void> Function()? onLike;
  final Future<void> Function()? onDislike;
  final VoidCallback? onAccounting;
  final VoidCallback? onCopy;
  final VoidCallback onOpenLink;
  final VoidCallback onOpenMap;
  final Widget? trailing;
  final String tableName;
  final bool showSubEvents;
  final bool browse;
  final bool recommendationDetail;
  final RecommendationUnmarkedFields unmarkedFilterFields;

  const WidgetsEventCard({
    super.key,
    required this.controllerEvent,
    required this.eventViewModel,
    required this.tableName,
    this.onTap,
    this.onDelete,
    this.onLike,
    this.onDislike,
    this.onAccounting,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    this.trailing,
    this.showSubEvents = true,
    this.browse = false,
    this.recommendationDetail = false,
    this.unmarkedFilterFields = noRecommendationUnmarkedFields,
  });

  @override
  Widget build(BuildContext context) {
    return _WidgetsEventCardBody(
      controllerEvent: controllerEvent,
      eventViewModel: eventViewModel,
      tableName: tableName,
      onTap: onTap,
      onDelete: onDelete,
      onLike: onLike,
      onDislike: onDislike,
      onAccounting: onAccounting,
      onCopy: onCopy,
      onOpenMap: onOpenMap,
      onOpenLink: onOpenLink,
      trailing: trailing,
      showSubEvents: showSubEvents,
      browse: browse,
      recommendationDetail: recommendationDetail,
      unmarkedFilterFields: unmarkedFilterFields,
    );
  }

  static Widget link({required String text, required VoidCallback onTap}) {
    return Builder(
      builder: (context) => InkWell(
        onTap: onTap,
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }

  static Widget tags({
    required BuildContext context,
    required List<String>? typeList,
  }) {
    if (typeList == null) {
      return const SizedBox.shrink();
    }
    final colorScheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: typeList.map((type) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            type,
            style: TextStyle(
              color: colorScheme.onPrimaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _WidgetsEventCardBody extends StatefulWidget {
  final ControllerEvent controllerEvent;
  final EventViewModel eventViewModel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final Future<void> Function()? onLike;
  final Future<void> Function()? onDislike;
  final VoidCallback? onAccounting;
  final VoidCallback? onCopy;
  final VoidCallback onOpenMap;
  final VoidCallback onOpenLink;
  final Widget? trailing;
  final String tableName;
  final bool showSubEvents;
  final bool browse;
  final bool recommendationDetail;
  final RecommendationUnmarkedFields unmarkedFilterFields;

  const _WidgetsEventCardBody({
    required this.controllerEvent,
    required this.eventViewModel,
    required this.tableName,
    this.onTap,
    this.onDelete,
    this.onLike,
    this.onDislike,
    this.onAccounting,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    this.trailing,
    this.showSubEvents = true,
    required this.browse,
    required this.recommendationDetail,
    required this.unmarkedFilterFields,
  });

  @override
  State<_WidgetsEventCardBody> createState() => _WidgetsEventCardBodyState();
}

class _WidgetsEventCardBodyState extends State<_WidgetsEventCardBody> {
  bool _isUpdatingPreference = false;

  Future<void> _updatePreference(Future<void> Function() action) async {
    if (_isUpdatingPreference) return;
    setState(() => _isUpdatingPreference = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _isUpdatingPreference = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTimeFormatter.dateOnly(DateTime.now());
    final eventDate =
        widget.eventViewModel.endDate ?? widget.eventViewModel.firstEventDate;

    final forecast = context.select<ControllerEvent, List<EventWeather>?>(
      (controller) => controller.getForecast(
        locationDisplay: widget.eventViewModel.locationDisplay,
      ),
    );

    final showWeatherIcon =
        forecast != null && forecast.isNotEmpty && !eventDate.isBefore(now);

    final todayWeather = forecast != null && forecast.isNotEmpty
        ? forecast.first
        : null;

    final loc = AppLocalizations.of(context)!;
    final currentAccount = context.select<ControllerAuth, String>(
      (auth) => normalizeText(auth.currentAccount),
    );
    final isAdmin = context.select<ControllerAuth, bool>(
      (auth) => auth.isSysAdmin,
    );
    final isApproved = context.select<ControllerEvent, bool>(
      (controller) =>
          controller
              .findEventById(widget.eventViewModel.event.id)
              ?.isApproved ??
          widget.eventViewModel.event.isApproved,
    );
    final isFavorite = widget.browse
        ? context.select<ControllerEvent, bool>((controller) {
            final row = controller.findEventById(widget.eventViewModel.id);
            return (row ?? widget.eventViewModel.event).isLike == true;
          })
        : widget.eventViewModel.isLike == true;
    final isRecommendedSubmission =
        widget.tableName == TableNames.recommendEvents ||
        widget.tableName == TableNames.recommendPlaces;
    final recommendationTone = switch (widget.tableName) {
      TableNames.recommendEvents => DashboardNotebookTone.clay,
      TableNames.recommendPlaces => DashboardNotebookTone.sage,
      _ => null,
    };
    final recommendationAccent = recommendationTone?.accent(context);
    final recommendationTint = recommendationTone?.paperTint(context);
    final isOwnSubmission =
        currentAccount.isNotEmpty &&
        normalizedTextEquals(
          currentAccount,
          widget.eventViewModel.event.account,
        );
    final showPublicationStatus =
        isRecommendedSubmission &&
        (isOwnSubmission || (isAdmin && !isApproved));
    final canUnpublish =
        isRecommendedSubmission &&
        isOwnSubmission &&
        isApproved &&
        widget.controllerEvent.canUnpublishSubmission(
          widget.eventViewModel.event,
        );
    final unpublishing =
        canUnpublish &&
        context.select<ControllerEvent, bool>(
          (c) => c.isUnpublishingSubmission(widget.eventViewModel.event.id),
        );
    final canModerate =
        isRecommendedSubmission &&
        currentAccount.isNotEmpty &&
        isApproved &&
        !isOwnSubmission;
    Widget moderationMenu() => RecommendationModerationButton(
      kind: widget.tableName == TableNames.recommendEvents ? 'event' : 'place',
      id: widget.eventViewModel.event.id,
      onChanged: () => widget.controllerEvent.loadEvents(force: true),
    );
    final browsePlace =
        widget.browse && widget.tableName == TableNames.recommendPlaces;
    final browseActivity =
        widget.browse && widget.tableName == TableNames.recommendEvents;
    final date = widget.eventViewModel.dateRange;
    final tags = widget.eventViewModel.tags;
    final coverValue = isRecommendedSubmission
        ? (widget.eventViewModel.event.reviewedCover
              ? recommendationInlineCover(widget.eventViewModel.masterGraphUrl)
              : null)
        : widget.eventViewModel.masterGraphUrl;
    final coverImage = coverValue == null || coverValue.isEmpty
        ? null
        : WidgetsEventImage(
            value: coverValue,
            allowNetwork: !isRecommendedSubmission,
            preserveAspectRatio: true,
          );
    final discoveryHighlights = _discoveryHighlights(loc, now);
    Widget buildHeader() {
      return Row(
        children: [
          // 天氣 Icon
          if (showWeatherIcon && todayWeather != null)
            IconButton(
              icon: Container(
                width: 42,
                height: 42,
                decoration:
                    todayWeather.main == 'Clouds' || todayWeather.main == 'Rain'
                    ? BoxDecoration(
                        color: Colors.grey.shade300,
                        shape: BoxShape.circle,
                      )
                    : null,
                padding: const EdgeInsets.all(1),
                child: WidgetsWeatherIcon(icon: todayWeather.icon),
              ),
              tooltip:
                  '${localizeWeatherCondition(loc, todayWeather.main)} ${todayWeather.temp.toStringAsFixed(1)}°C',
              onPressed: () async {
                if (!context.mounted) return;
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(loc.weatherForecast),
                        const WeatherSourceAttribution(),
                      ],
                    ),
                    content: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.6,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: forecast.map((w) {
                            String tmp =
                                '${loc.weatherTemperature}: ${w.temp.toStringAsFixed(1)}°C';
                            if (w.temp.toStringAsFixed(1) !=
                                w.tempMin.toStringAsFixed(1)) {
                              tmp =
                                  '$tmp\n${loc.weatherMinimum}: ${w.tempMin.toStringAsFixed(1)}°C';
                            }
                            if (w.temp.toStringAsFixed(1) !=
                                w.tempMax.toStringAsFixed(1)) {
                              tmp =
                                  '$tmp\n${loc.weatherMaximum}: ${w.tempMax.toStringAsFixed(1)}°C';
                            }
                            tmp = '$tmp\n';
                            return ListTile(
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration:
                                    w.main == 'Clouds' || w.main == 'Rain'
                                    ? BoxDecoration(
                                        color: Colors.grey.shade300,
                                        shape: BoxShape.circle,
                                      )
                                    : null,
                                padding: const EdgeInsets.all(1),
                                child: WidgetsWeatherIcon(icon: w.icon),
                              ),
                              title: Text(
                                '${DateFormat.Md(loc.localeName).add_Hm().format(w.date)} ${localizeWeatherCondition(loc, w.main)}',
                              ),
                              subtitle: Text(tmp),
                            );
                          }).toList(),
                        ),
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
            ),

          Gaps.w8,
          Expanded(
            child: Text(
              widget.eventViewModel.name,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: widget.recommendationDetail ? 24 : 18,
                height: 1.25,
                color: colorScheme.onSurface,
              ),
              softWrap: true, // 允許換行
              overflow: TextOverflow.visible, // 文字超過不截斷
              //overflow: TextOverflow.ellipsis, // 防止文字過長
            ),
          ),
          if (widget.trailing != null)
            Builder(
              builder: (context) {
                // 這裡的 context 已經在 widget 樹內，可以安全使用 Provider
                return widget.trailing!;
              },
            ),
          if ((widget.browse || widget.recommendationDetail) && canModerate)
            moderationMenu(),
        ],
      );
    }

    Widget infoRow(IconData icon, String text, {VoidCallback? onTap}) {
      final row = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
              Gaps.w8,
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return onTap == null ? row : Tooltip(message: loc.openMap, child: row);
    }

    Widget dateBanner(String text) {
      final ink = recommendationAccent ?? colorScheme.onTertiaryContainer;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: recommendationTint ?? colorScheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(
              color: recommendationAccent ?? colorScheme.tertiary,
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.event_available_rounded, size: 20, color: ink),
            Gaps.w8,
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget placeLocation(String text) {
      final ink = recommendationAccent ?? colorScheme.onSecondaryContainer;
      return Tooltip(
        message: loc.openMap,
        child: InkWell(
          onTap: widget.onOpenMap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: recommendationTint ?? colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.explore_rounded, color: ink, size: 22),
                Gaps.w8,
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(color: ink, fontWeight: FontWeight.w700),
                  ),
                ),
                Icon(Icons.directions_rounded, color: ink, size: 19),
              ],
            ),
          ),
        ),
      );
    }

    Widget actions() => Wrap(
      spacing: eventCardActionSpacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.onLike != null)
          if (widget.browse)
            FilterChip(
              avatar: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 18,
              ),
              label: Text(loc.recommendationFavorite),
              selected: isFavorite,
              showCheckmark: false,
              onSelected: _isUpdatingPreference
                  ? null
                  : (_) => _updatePreference(widget.onLike!),
            )
          else
            PressButton(
              isPress: widget.eventViewModel.isLike,
              color: Colors.pinkAccent,
              onPressed: _isUpdatingPreference
                  ? null
                  : () => _updatePreference(widget.onLike!),
              pressedIcon: Icons.favorite_outlined,
              unPressedIcon: Icons.favorite_outline,
              tooltip: loc.like,
            ),
        if (widget.onCopy != null)
          EventCardActionButton(
            icon: Icons.copy_all_outlined,
            tooltip: loc.copyContent,
            onPressed: widget.onCopy,
          ),
        if (widget.onDislike != null)
          PressButton(
            isPress: widget.eventViewModel.isDislike,
            color: colorScheme.onSurfaceVariant,
            onPressed: _isUpdatingPreference
                ? null
                : () => _updatePreference(widget.onDislike!),
            pressedIcon: Icons.sentiment_neutral_sharp,
            unPressedIcon: Icons.sentiment_dissatisfied_outlined,
            tooltip: loc.dislike,
          ),
        if (widget.onAccounting != null)
          EventCardActionButton(
            icon: Icons.currency_exchange,
            tooltip: loc.accountRecords,
            onPressed: widget.onAccounting,
          ),
        if (widget.eventViewModel.canDelete && widget.onDelete != null)
          EventCardActionButton(
            icon: Icons.delete,
            color: colorScheme.error,
            tooltip: loc.delete,
            onPressed: widget.onDelete,
          ),
      ],
    );

    Widget reviewStatus() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isRecommendedSubmission &&
            widget.eventViewModel.event.requiresReuseReview)
          if (widget.eventViewModel.event.reuseCredit case final String credit)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(credit),
            ),
        if (isRecommendedSubmission && currentAccount.isNotEmpty)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!widget.browse && !widget.recommendationDetail && canModerate)
                moderationMenu(),
              if (isAdmin && widget.eventViewModel.event.requiresReuseReview)
                TextButton(
                  onPressed: () => editRecommendationReusePermission(
                    context,
                    kind: widget.tableName == TableNames.recommendEvents
                        ? 'event'
                        : 'place',
                    id: widget.eventViewModel.event.id,
                    credit: widget.eventViewModel.event.reuseCredit,
                    onChanged: () =>
                        widget.controllerEvent.loadEvents(force: true),
                  ),
                  child: Text(loc.recommendationReusePermission),
                ),
            ],
          ),
        if (showPublicationStatus)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Tooltip(
                  message: isApproved
                      ? loc.publishedSubmissionTooltip
                      : loc.recommendationPrivateSubmissionHint,
                  child: Chip(
                    avatar: Icon(
                      isApproved ? Icons.public : Icons.visibility_off_outlined,
                      size: 16,
                    ),
                    label: Text(
                      isApproved
                          ? loc.publishedSubmission
                          : loc.unpublishedSubmission,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                if (canUnpublish)
                  TextButton.icon(
                    icon: const Icon(Icons.visibility_off_outlined, size: 18),
                    label: Text(loc.recommendationAuthorUnpublish),
                    onPressed: unpublishing
                        ? null
                        : () async {
                            final controller = widget.controllerEvent;
                            final event = widget.eventViewModel.event;
                            final current = controller.captureDataScope();
                            final scope = inheritRouteViewScope(context, (
                              changes: Listenable.merge([
                                controller,
                                controller.auth,
                              ]),
                              isCurrent: () =>
                                  current() &&
                                  !controller.auth.isOfflineUnlocked,
                            ));
                            await confirmRecommendationUnpublish(
                              context,
                              title: event.name,
                              scope: scope,
                              unpublish: () =>
                                  controller.unpublishSubmission(event),
                            );
                          },
                  ),
              ],
            ),
          ),
      ],
    );

    Widget highlightChips() => Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          for (final highlight in discoveryHighlights)
            Chip(
              avatar: Icon(highlight.icon, size: 16),
              label: Text(highlight.label),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );

    if (widget.recommendationDetail) {
      final event = widget.eventViewModel;
      return WidgetsRecommendationDetail(
        event: event,
        attraction: widget.tableName == TableNames.recommendPlaces,
        heading: buildHeader(),
        cover: coverImage,
        tags: tags.isEmpty
            ? null
            : WidgetsEventCard.tags(context: context, typeList: tags),
        reviewStatus: reviewStatus(),
        highlights: discoveryHighlights.isEmpty ? null : highlightChips(),
        onOpenMap: event.hasLocation ? widget.onOpenMap : null,
        onOpenSource: event.masterUrl?.trim().isNotEmpty == true
            ? widget.onOpenLink
            : null,
        onOpenSubEventSource: (sub) =>
            widget.controllerEvent.onOpenLink(event, source: sub),
      );
    }

    final content = Padding(
      padding: EdgeInsets.fromLTRB(16, 15, 16, widget.browse ? 12 : 72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (browseActivity && date.isNotEmpty) ...[dateBanner(date), Gaps.h8],
          if (widget.browse && widget.eventViewModel.hasLocation) ...[
            if (browsePlace)
              placeLocation(
                [
                  widget.eventViewModel.event.city,
                  widget.eventViewModel.event.location,
                ].where((part) => part.trim().isNotEmpty).join(' · '),
              )
            else
              infoRow(
                Icons.location_on_rounded,
                widget.eventViewModel.locationDisplay,
                onTap: widget.onOpenMap,
              ),
            Gaps.h8,
          ],
          if (browsePlace && tags.isNotEmpty) ...[
            WidgetsEventCard.tags(context: context, typeList: tags),
            Gaps.h8,
          ],
          buildHeader(),
          if (isRecommendedSubmission) reviewStatus(),
          if (widget.browse &&
              (widget.unmarkedFilterFields.price ||
                  widget.unmarkedFilterFields.venue ||
                  widget.unmarkedFilterFields.age))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final label in [
                    if (widget.unmarkedFilterFields.price)
                      loc.recommendationPriceUnmarked,
                    if (widget.unmarkedFilterFields.venue)
                      loc.recommendationVenueUnmarked,
                    if (widget.unmarkedFilterFields.age)
                      loc.recommendationAgeUnmarked,
                  ])
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DashboardNotebookTone.honey.paperTint(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: DashboardNotebookTone.honey.accent(
                                context,
                              ),
                            ),
                      ),
                    ),
                ],
              ),
            ),
          Gaps.h8,
          if (!browseActivity && date.isNotEmpty) dateBanner(date),
          if (discoveryHighlights.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Wrap(
                spacing: 7,
                runSpacing: 7,
                children: discoveryHighlights
                    .map(
                      (highlight) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              highlight.icon,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            Gaps.w8,
                            Text(
                              highlight.label,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          if (!browsePlace && date.isNotEmpty && tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: WidgetsEventCard.tags(
                context: context,
                typeList: widget.eventViewModel.tags,
              ),
            ),
          if (!widget.browse && widget.eventViewModel.hasLocation)
            widget.tableName == TableNames.recommendPlaces
                ? placeLocation(widget.eventViewModel.locationDisplay)
                : infoRow(
                    Icons.location_on_rounded,
                    widget.eventViewModel.locationDisplay,
                    onTap: widget.onOpenMap,
                  ),
          if (widget.tableName == TableNames.recommendPlaces &&
              widget.eventViewModel.businessHours.isNotEmpty)
            infoRow(
              Icons.schedule_rounded,
              '${loc.businessHours}: ${widget.eventViewModel.businessHours}',
            ),
          if (!browsePlace && date.isEmpty && tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: WidgetsEventCard.tags(
                context: context,
                typeList: widget.eventViewModel.tags,
              ),
            ),
          if (widget.browse && coverImage != null) ...[Gaps.h8, coverImage],
          if (widget.eventViewModel.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                widget.eventViewModel.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ),
          if (widget.eventViewModel.masterUrl?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: TextButton.icon(
                onPressed: widget.onOpenLink,
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(loc.clickHereToSeeMore),
              ),
            ),
          if (widget.showSubEvents &&
              widget.eventViewModel.subEvents.isNotEmpty)
            Column(
              children: [
                for (final sub in widget.eventViewModel.subEvents)
                  WidgetsEventSubCard(
                    key: ValueKey(sub.id),
                    event: sub,
                    onOpenLink: widget.onOpenLink,
                  ),
              ],
            ),
          if (widget.browse) ...[const Divider(), actions()],
        ],
      ),
    );

    final cardContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recommendationTint != null)
          SizedBox(
            height: 5,
            width: double.infinity,
            child: ColoredBox(color: recommendationTint),
          ),
        if (!widget.browse && coverImage != null) coverImage,
        content,
      ],
    );
    final container = Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color:
              recommendationAccent?.withValues(alpha: .35) ??
              colorScheme.outlineVariant,
        ),
      ),
      color: isRecommendedSubmission
          ? notebookPaper(context)
          : colorScheme.surface,
      surfaceTintColor: isRecommendedSubmission
          ? Colors.transparent
          : colorScheme.surfaceTint,
      elevation: 1.5,
      child: widget.browse
          ? InkWell(onTap: widget.onTap, child: cardContent)
          : cardContent,
    );

    if (widget.browse) return container;
    return GestureDetector(
      onTap: widget.eventViewModel.subEvents.isEmpty ? null : widget.onTap,
      child: Stack(
        children: [
          container,
          PositionedDirectional(
            end: Gaps.w16.width,
            bottom: Gaps.h8.height,
            child: actions(),
          ),
        ],
      ),
    );
  }

  List<_DiscoveryHighlight> _discoveryHighlights(
    AppLocalizations loc,
    DateTime today,
  ) {
    if (widget.tableName != TableNames.recommendEvents) return const [];
    final highlights = <_DiscoveryHighlight>[];
    final startDate = widget.eventViewModel.startDate;
    if (startDate != null) {
      final normalizedStart = DateTimeFormatter.dateOnly(startDate);
      final days = normalizedStart.difference(today).inDays;
      if (days < 0) {
        final endDate = widget.eventViewModel.endDate;
        final normalizedEnd = endDate == null
            ? null
            : DateTimeFormatter.dateOnly(endDate);
        if (normalizedEnd != null && normalizedEnd.isAfter(today)) {
          highlights.add(
            _DiscoveryHighlight(
              Icons.play_circle_outline,
              loc.ongoingUntil(
                DateFormat.Md(loc.localeName).format(normalizedEnd),
              ),
            ),
          );
        } else {
          highlights.add(
            _DiscoveryHighlight(Icons.timer_outlined, loc.endsToday),
          );
        }
      } else if (days == 0) {
        highlights.add(
          _DiscoveryHighlight(Icons.today_outlined, loc.startsToday),
        );
      } else if (days == 1) {
        highlights.add(
          _DiscoveryHighlight(Icons.event_outlined, loc.startsTomorrow),
        );
      } else if (days <= 30) {
        highlights.add(
          _DiscoveryHighlight(
            Icons.event_note_outlined,
            loc.startsInDays(days),
          ),
        );
      }
      if (normalizedStart.weekday == DateTime.saturday ||
          normalizedStart.weekday == DateTime.sunday) {
        highlights.add(
          _DiscoveryHighlight(Icons.weekend_outlined, loc.weekendEvent),
        );
      }
      final endDate = widget.eventViewModel.endDate;
      if (endDate != null) {
        final durationDays =
            DateTimeFormatter.dateOnly(
              endDate,
            ).difference(normalizedStart).inDays +
            1;
        if (durationDays > 1) {
          highlights.add(
            _DiscoveryHighlight(
              Icons.date_range_outlined,
              loc.multiDayEvent(durationDays),
            ),
          );
        }
      }
    }
    final sessionCount = widget.eventViewModel.subEvents.length;
    if (sessionCount > 0) {
      highlights.add(
        _DiscoveryHighlight(
          Icons.format_list_numbered,
          loc.eventSessionCount(sessionCount),
        ),
      );
    }
    return highlights;
  }
}

class _DiscoveryHighlight {
  const _DiscoveryHighlight(this.icon, this.label);

  final IconData icon;
  final String label;
}
