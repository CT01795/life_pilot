import 'package:flutter/material.dart';
import 'package:life_pilot/apps/config_app.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:provider/provider.dart';

class LanguageToggleDropdown extends StatelessWidget {
  final bool compact;

  const LanguageToggleDropdown({super.key, this.compact = false});

  String getLanguageDisplayName(BuildContext context, String code) {
    final loc = AppLocalizations.of(context)!;
    switch (code) {
      case Locales.en:
        return loc.languageEnglish;
      case Locales.zh:
        return loc.languageChinese;
      case Locales.ja:
        return loc.languageJapanese;
      case Locales.ko:
        return loc.languageKorean;
      default:
        return code.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<ProviderLocale>();
    final chrome = NotebookChrome.of(context);
    return PopupMenuButton<Locale>(
      initialValue: locale.locale,
      tooltip: AppLocalizations.of(context)!.language,
      color: chrome.surface,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 220),
      position: PopupMenuPosition.under,
      onSelected: (newLocale) {
        context.read<ProviderLocale>().setLocale(locale: newLocale);
      },
      itemBuilder: (context) {
        return AppConfig.supportedLocales.map((itemLocale) {
          final isSelected = itemLocale == locale.locale;
          return PopupMenuItem<Locale>(
            value: itemLocale,
            height: kMinInteractiveDimension,
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: isSelected
                      ? Icon(Icons.check, color: chrome.selectedInk, size: 20)
                      : null,
                ),
                Gaps.w8,
                Expanded(
                  child: Text(
                    getLanguageDisplayName(context, itemLocale.languageCode),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: chrome.ink),
                  ),
                ),
              ],
            ),
          );
        }).toList();
      },
      child: SizedBox(
        width: compact ? 48 : null,
        height: kToolbarHeight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 6),
          child: Row(
            mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.language, color: chrome.ink, size: 28),
              if (!compact) ...[
                Gaps.w8,
                Text(
                  getLanguageDisplayName(context, locale.locale.languageCode),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(color: chrome.ink, fontSize: 12),
                ),
                Icon(Icons.arrow_drop_down, color: chrome.ink, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
