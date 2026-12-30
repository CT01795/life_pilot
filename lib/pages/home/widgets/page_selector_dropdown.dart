import 'package:flutter/material.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:provider/provider.dart';

class PageSelectorDropdown extends StatelessWidget {
  const PageSelectorDropdown({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ControllerPageMain>(
      builder: (context, controller, _) => PageSelectorControl(
        pages: controller.availablePages,
        selectedPage: controller.selectedPage,
        onChanged: controller.changePage,
      ),
    );
  }
}

class PageSelectorControl extends StatelessWidget {
  const PageSelectorControl({
    super.key,
    required this.pages,
    required this.selectedPage,
    required this.onChanged,
  });

  final List<PageType> pages;
  final PageType selectedPage;
  final ValueChanged<PageType> onChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (pages.isEmpty) return const SizedBox.shrink();
    final chrome = NotebookChrome.of(context);
    final selected = pages.contains(selectedPage) ? selectedPage : pages.first;
    return DropdownButtonHideUnderline(
      child: DropdownButton<PageType>(
        isExpanded: true,
        value: selected,
        style: TextStyle(color: chrome.ink),
        dropdownColor: chrome.surface,
        iconEnabledColor: chrome.ink,
        selectedItemBuilder: (context) {
          return pages.map((page) {
            final title = page.title(loc: loc);
            return Tooltip(
              message: title,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          }).toList();
        },
        items: pages.map((page) {
          return DropdownMenuItem(
            value: page,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: page == selected ? chrome.selected : null,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                page.title(loc: loc),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: page == selected
                    ? TextStyle(
                        color: chrome.selectedInk,
                        fontWeight: FontWeight.w700,
                      )
                    : null,
              ),
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      ),
    );
  }
}
