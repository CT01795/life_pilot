import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class WidgetsAccountSearchField extends StatelessWidget {
  const WidgetsAccountSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        enabled: enabled,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          filled: true,
          fillColor: notebookPaper(context),
          prefixIcon: Icon(
            Icons.search,
            color: DashboardNotebookTone.honey.accent(context),
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: AppLocalizations.of(context)!.clear,
                  icon: const Icon(Icons.clear),
                  onPressed: enabled
                      ? () {
                          controller.clear();
                          onClear();
                        }
                      : null,
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          isDense: true,
        ),
        onChanged: onChanged,
        onSubmitted: onChanged,
      ),
    ),
  );
}
