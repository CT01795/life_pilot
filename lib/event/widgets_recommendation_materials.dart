import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Administrative preview only. External images are never fetched here.
class WidgetsRecommendationMaterials extends StatelessWidget {
  const WidgetsRecommendationMaterials({
    super.key,
    required this.detail,
    required this.checked,
    required this.onChanged,
  });

  final RecommendationReportDetail detail;
  final Set<RecommendationMaterial> checked;
  final void Function(RecommendationMaterial, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (detail.account case final String account) Text(account),
        if (detail.hasSourceReview) ...[
          Text(
            loc.recommendationReviewSource(
              detail.importSource ?? loc.recommendationReviewNoImportSource,
            ),
          ),
          if (detail.importSource != null) ...[
            Text(
              loc.recommendationReviewAcquisition(
                switch (detail.acquisitionStatus) {
                  RecommendationAcquisitionStatus.verified =>
                    loc.recommendationReviewAcquisitionVerified,
                  RecommendationAcquisitionStatus.provisionalUnverified =>
                    loc.recommendationReviewAcquisitionProvisional,
                  RecommendationAcquisitionStatus.notAllowed =>
                    loc.recommendationReviewAcquisitionNotAllowed,
                  RecommendationAcquisitionStatus.unknown =>
                    loc.recommendationReviewAcquisitionUnknown,
                },
              ),
            ),
            Text(
              loc.recommendationReviewCredit(
                detail.reuseCredit ?? loc.recommendationReviewCreditMissing,
              ),
            ),
            Text(loc.recommendationReviewSourceHint),
          ],
          const Divider(),
        ] else
          Text(loc.recommendationReviewSourceUnavailable),
        if (detail.description case final String description) Text(description),
        if (recommendationInlineCover(detail.cover) case final String cover
            when cover.isNotEmpty)
          WidgetsEventImage(value: cover, allowNetwork: false),
        if (detail.hasRemoteCover)
          Text(loc.recommendationExternalCoverLinkOnly),
        _originalLink(loc, detail.url),
        for (final child in detail.subEvents) ...[
          ListTile(title: Text(child.name), subtitle: Text(child.description)),
          if (recommendationInlineCover(child.cover) case final String cover
              when cover.isNotEmpty)
            WidgetsEventImage(value: cover, allowNetwork: false),
          if (isRemoteRecommendationCover(child.cover))
            Text(loc.recommendationExternalCoverLinkOnly),
          _originalLink(loc, child.url),
        ],
        const Divider(),
        Text(loc.recommendationMaterialsReviewHint),
        for (final part in RecommendationMaterial.values)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            key: ValueKey(part),
            value: checked.contains(part),
            onChanged: (value) => onChanged(part, value == true),
            title: Text(switch (part) {
              RecommendationMaterial.body => loc.recommendationReviewBody,
              RecommendationMaterial.cover => loc.recommendationReviewCover,
              RecommendationMaterial.subEvents =>
                loc.recommendationReviewSubEvents,
            }),
          ),
      ],
    );
  }

  Widget _originalLink(AppLocalizations loc, String? url) {
    final uri = Uri.tryParse(url ?? '');
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return const SizedBox.shrink();
    }
    return TextButton(
      onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication),
      child: Text(loc.clickHereToSeeMore),
    );
  }
}
