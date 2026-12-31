import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';

/// Shared pre-login presentation. Only the host can start account setup.
class VendorRecruitmentCard extends StatelessWidget {
  const VendorRecruitmentCard({
    super.key,
    required this.onCreateAccount,
    this.applying = false,
  });

  final VoidCallback? onCreateAccount;
  final bool applying;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    return Card(
      elevation: 0,
      color: chrome.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: chrome.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _VendorBadge(
              Icons.storefront_outlined,
              loc.vendorCreateAccountTitle,
            ),
            const SizedBox(height: 10),
            Text(
              loc.vendorRecruitmentHeadline,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: chrome.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              loc.vendorRecruitmentBenefit,
              style: TextStyle(color: chrome.ink),
            ),
            const SizedBox(height: 8),
            Text(
              applying
                  ? loc.vendorRecruitmentAfterApproval
                  : loc.vendorRecruitmentReview,
              style: TextStyle(color: chrome.mutedInk),
            ),
            if (applying) ...[
              const SizedBox(height: 6),
              Text(
                loc.vendorRecruitmentReview,
                style: TextStyle(color: chrome.mutedInk),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: chrome.selectedInk,
                    foregroundColor: chrome.selected,
                  ),
                  onPressed: onCreateAccount,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: AdaptiveButtonLabel(loc.vendorCreateAccountAction),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: chrome.ink),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const _VendorListingExample(),
                  ),
                  icon: const Icon(Icons.visibility_outlined),
                  label: AdaptiveButtonLabel(loc.vendorListingExampleAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VendorBadge extends StatelessWidget {
  const _VendorBadge(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tone = DashboardNotebookTone.clay;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: tone.paperTint(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: tone.accent(context)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(label, style: TextStyle(color: tone.accent(context))),
            ),
          ],
        ),
      ),
    );
  }
}

class _VendorListingExample extends StatelessWidget {
  const _VendorListingExample();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final steps = [
      (Icons.bookmark_border, loc.vendorExampleSave, loc.vendorExampleSaveHint),
      (
        Icons.event_available_outlined,
        loc.addToCalendarHint,
        loc.vendorExampleCalendarHint,
      ),
      (
        Icons.open_in_new,
        loc.vendorExampleOriginalSite,
        loc.vendorExampleOriginalSiteHint,
      ),
    ];
    return AlertDialog(
      scrollable: true,
      backgroundColor: chrome.surface,
      surfaceTintColor: Colors.transparent,
      title: Text(
        loc.vendorListingExampleAction,
        style: TextStyle(color: chrome.ink),
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _VendorBadge(Icons.event_outlined, loc.vendorExampleActivity),
            const SizedBox(height: 10),
            Text(
              loc.vendorExampleNotice,
              style: TextStyle(color: chrome.mutedInk),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: chrome.selected,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  for (final (icon, title, detail) in steps)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 20, color: chrome.selectedInk),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    color: chrome.selectedInk,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  detail,
                                  style: TextStyle(color: chrome.selectedInk),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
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
    );
  }
}
