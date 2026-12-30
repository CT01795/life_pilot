import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Shared presentation only; the editor supplies the direction and validation.
class WidgetsLedgerAmountField extends StatelessWidget {
  const WidgetsLedgerAmountField({
    super.key,
    required this.controller,
    required this.points,
    required this.positive,
    required this.saving,
    required this.onDirection,
    this.currency,
    this.errorText,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final bool points, positive, saving;
  final ValueChanged<bool> onDirection;
  final String? currency, errorText;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final unit = points ? loc.pointsUnit : currency;
    String label(bool increase) => points
        ? (increase ? loc.eventPointIncrease : loc.eventPointDecrease)
        : (increase ? loc.eventIncome : loc.eventExpense);
    return Material(
      color: notebookPaper(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: chrome.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final increase in points ? [true, false] : [false, true])
                  _directionChip(context, increase, label(increase)),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              readOnly: saving,
              decoration: InputDecoration(
                labelText: loc.recordValue,
                suffixIconConstraints: const BoxConstraints(minHeight: 48),
                suffixIcon: unit == null
                    ? null
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 8,
                          end: 12,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            unit,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                      ),
                errorText: errorText,
                errorMaxLines: 3,
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: !points),
              inputFormatters: inputFormatters,
            ),
          ],
        ),
      ),
    );
  }

  Widget _directionChip(BuildContext context, bool increase, String label) {
    final tone = increase
        ? DashboardNotebookTone.sage
        : DashboardNotebookTone.clay;
    final ink = tone.accent(context);
    final selected = increase == positive;
    return ChoiceChip(
      selected: selected,
      selectedColor: tone.paperTint(context),
      labelStyle: selected
          ? TextStyle(color: ink, fontWeight: FontWeight.w700)
          : null,
      avatar: ExcludeSemantics(
        child: Icon(
          increase ? Icons.add_circle_outline : Icons.remove_circle_outline,
          size: 18,
          color: ink,
        ),
      ),
      label: Text(label),
      onSelected: saving ? null : (_) => onDirection(increase),
    );
  }
}
