import 'package:flutter/material.dart';
import 'package:life_pilot/apps/controller_appearance.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/auth/model_family_handbook_access.dart';
import 'package:life_pilot/auth/page_account_security.dart';
import 'package:life_pilot/apps/page_module_authorization.dart';
import 'package:life_pilot/apps/page_settings.dart';
import 'package:life_pilot/apps/family_handbook_entry.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/pages/home/widgets/dialogs/draggable_resizable_dialog.dart';
import 'package:life_pilot/pages/home/widgets/dialogs/legal_document_dialog.dart';
import 'package:life_pilot/feedback/controller_feedback.dart';
import 'package:life_pilot/feedback/page_feedback.dart';
import 'package:life_pilot/feedback/service_feedback.dart';
import 'package:life_pilot/pages/home/controller_personal_export.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/page_subscription_plans.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/widgets/widgets_export_feedback.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:provider/provider.dart';

class UserMenuButton extends StatefulWidget {
  const UserMenuButton({
    super.key,
    this.offlineLock,
    this.offlineStorageSettings,
    this.offlineAccount,
    this.offlineFamilyHandbook,
  });

  final VoidCallback? offlineLock;
  final VoidCallback? offlineStorageSettings;
  final String? offlineAccount;
  final VoidCallback? offlineFamilyHandbook;

  @override
  State<UserMenuButton> createState() => _UserMenuButtonState();
}

class _UserMenuButtonState extends State<UserMenuButton> {
  late final _export = ControllerPersonalExport();

  @override
  void dispose() {
    _export.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final appearance = context.watch<ControllerAppearance?>();
    final appearanceEntry = CheckedPopupMenuItem<String>(
      value: 'appearance',
      checked: appearance?.isDark ?? false,
      child: Text(loc.darkNotebookMode),
    );
    if (widget.offlineLock != null) {
      final showHandbook =
          widget.offlineFamilyHandbook != null &&
          FamilyHandbookAccess.matchesAccount(widget.offlineAccount);
      return _popup(
        context,
        onSelected: (value) {
          switch (value) {
            case 'appearance':
              appearance?.toggle();
            case 'storageSettings':
              widget.offlineStorageSettings?.call();
            case 'familyHandbook':
              if (showHandbook) widget.offlineFamilyHandbook?.call();
            case 'privacyPolicy':
              _openLegalDocument(context, assetPath: 'web/privacy.html');
            case 'termsOfService':
              _openLegalDocument(context, assetPath: 'web/terms.html');
            case 'lock':
              widget.offlineLock?.call();
          }
        },
        itemBuilder: (_) => [
          _accountHeader(
            account: widget.offlineAccount,
            description:
                '${loc.offlineWorkspaceHint}\n${loc.offlineReconnectHint}',
          ),
          const PopupMenuDivider(),
          if (appearance != null) appearanceEntry,
          if (showHandbook)
            _entry(
              'familyHandbook',
              Icons.folder_special_outlined,
              familyHandbookTitle,
            ),
          if (widget.offlineStorageSettings != null)
            _entry(
              'storageSettings',
              Icons.storage_outlined,
              loc.dataStorageTitle,
            ),
          _entry(
            'privacyPolicy',
            Icons.privacy_tip_outlined,
            loc.privacyPolicy,
          ),
          _entry(
            'termsOfService',
            Icons.description_outlined,
            loc.termsOfService,
          ),
          const PopupMenuDivider(),
          _entry('lock', Icons.lock_outline, loc.offlineLockSwitch),
        ],
      );
    }
    final auth = context.watch<ModelAuthView>();
    final controller = context.read<ControllerAuth>();
    final showHandbook = context.select<ControllerAuth, bool>(
      (controller) => controller.canOpenFamilyHandbook,
    );
    final exportScope = ControllerPersonalExport.scopeOf(controller);
    final isSysAdmin = context.select<ControllerAuth, bool>(
      (controller) => controller.isSysAdmin,
    );
    final isVendor = context.select<ControllerAuth, bool>(
      (controller) => controller.isVendor,
    );
    final isCloudStorage = context.select<ControllerAuth, bool>(
      (controller) => controller.preferredStorage == DataStorageLocation.cloud,
    );
    if (auth.account == null || auth.account!.isEmpty) {
      return const SizedBox.shrink();
    }

    return _popup(
      context,
      exportState: _export,
      onSelected: (value) async {
        switch (value) {
          case 'appearance':
            await appearance?.toggle();
            break;
          case "feedback":
            _openFeedback(context);
            break;
          case "privacyPolicy":
            _openLegalDocument(context, assetPath: 'web/privacy.html');
            break;
          case "termsOfService":
            _openLegalDocument(context, assetPath: 'web/terms.html');
            break;
          case "dataStorage":
            await showDataStorageSettings(context, controller);
            break;
          case "moduleAuthorization":
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PageModuleAuthorization(),
              ),
            );
            break;
          case "subscriptionPlans":
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PageSubscriptionPlans(),
              ),
            );
            break;
          case "accountSecurity":
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PageAccountSecurity(),
              ),
            );
            break;
          case 'dataExport':
            await _requestDataExport(context, controller, exportScope, loc);
            break;
          case 'familyHandbook':
            await openFamilyHandbook(context, controller);
            break;
          case "logout":
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(loc.logout),
                content: Text(loc.logoutConfirmation),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(loc.cancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(loc.logout),
                  ),
                ],
              ),
            );
            if (confirmed != true) break;
            final error = await auth.logout();
            if (error != null && context.mounted) {
              AppNavigator.showErrorBar(
                auth.showLoginError(message: error, loc: loc),
              );
            }
            break;
        }
      },
      itemBuilder: (_) => [
        _accountHeader(
          account: auth.account!,
          description: auth.account!,
          showShortName: true,
        ),
        const PopupMenuDivider(),
        if (appearance != null) appearanceEntry,
        _entry('accountSecurity', Icons.security_outlined, loc.accountSecurity),
        if (showHandbook)
          _entry(
            'familyHandbook',
            Icons.folder_special_outlined,
            familyHandbookTitle,
          ),
        if (isSysAdmin && isCloudStorage)
          _entry(
            'moduleAuthorization',
            Icons.admin_panel_settings_outlined,
            loc.moduleAuthorization,
          ),
        if (!isVendor && (isSysAdmin || !auth.quotaFreePeriodActive))
          _entry(
            'subscriptionPlans',
            Icons.workspace_premium_outlined,
            loc.subscriptionPlansTitle,
          ),
        if (!isVendor) ...[
          _entry('dataStorage', Icons.storage_outlined, loc.dataStorageTitle),
          if (ControllerPersonalExport.canExport(controller, exportScope))
            _exportEntry(loc, local: !isCloudStorage, state: _export),
        ],
        _entry('feedback', Icons.feedback_outlined, loc.feedback),
        _entry('privacyPolicy', Icons.privacy_tip_outlined, loc.privacyPolicy),
        _entry(
          'termsOfService',
          Icons.description_outlined,
          loc.termsOfService,
        ),
        const PopupMenuDivider(),
        _entry('logout', Icons.logout_outlined, loc.logout),
      ],
    );
  }

  Widget _popup(
    BuildContext context, {
    required PopupMenuItemSelected<String> onSelected,
    required PopupMenuItemBuilder<String> itemBuilder,
    ControllerFileExport? exportState,
  }) {
    final width = (MediaQuery.sizeOf(context).width - 24).clamp(0.0, 360.0);
    final chrome = NotebookChrome.of(context);
    Widget button() => PopupMenuButton<String>(
      icon: Icon(Icons.account_circle, color: chrome.ink, size: 28),
      tooltip: AppLocalizations.of(context)!.userMenuButton,
      color: chrome.surface,
      surfaceTintColor: Colors.transparent,
      constraints: BoxConstraints(
        minWidth: width.clamp(0.0, 320.0),
        maxWidth: width,
      ),
      onSelected: onSelected,
      itemBuilder: itemBuilder,
    );
    if (exportState == null) return button();
    return ListenableBuilder(
      listenable: exportState,
      builder: (_, _) => button(),
    );
  }

  PopupMenuItem<String> _accountHeader({
    required String? account,
    required String description,
    bool showShortName = false,
  }) => PopupMenuItem<String>(
    enabled: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (account case final String name)
          Text(
            showShortName ? name.split('@').first : name,
            softWrap: true,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        Text(description, softWrap: true, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );

  PopupMenuItem<String> _exportEntry(
    AppLocalizations loc, {
    required bool local,
    required ControllerFileExport? state,
  }) {
    final busy = state?.running ?? false;
    return _entry(
      'dataExport',
      Icons.file_download_outlined,
      busy
          ? loc.exportInProgress
          : local
          ? '${loc.exportExcel} · ${loc.dataStorageLocal}'
          : loc.accountMenuDataExport,
      enabled: !busy,
    );
  }

  PopupMenuItem<String> _entry(
    String value,
    IconData icon,
    String label, {
    bool enabled = true,
  }) => PopupMenuItem<String>(
    value: value,
    enabled: enabled,
    child: Row(
      children: [
        Icon(icon),
        Gaps.w8,
        Expanded(child: Text(label, softWrap: true)),
      ],
    ),
  );

  void _openLegalDocument(BuildContext context, {required String assetPath}) {
    showDialog(
      context: context,
      builder: (_) => LegalDocumentDialog(assetPath: assetPath),
    );
  }

  Future<void> _requestDataExport(
    BuildContext context,
    ControllerAuth auth,
    ModelPersonalDataScope scope,
    AppLocalizations loc,
  ) async {
    bool current() =>
        context.mounted && ControllerPersonalExport.canExport(auth, scope);
    if (!current()) return;
    if (scope.storage == DataStorageLocation.cloud) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(loc.requestDataExport),
          content: Text(loc.dataExportRequestDescription),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(loc.continueLabel),
            ),
          ],
        ),
      );
      if (confirmed != true || !current()) return;
    }
    if (!context.mounted) return;
    final result = await _export.export(
      auth: auth,
      scope: scope,
      exporter: context.read<ServiceExportPlatform>(),
      loc: loc,
    );
    if (!context.mounted || !current()) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(fileExportMessage(loc, result))));
  }

  void _openFeedback(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (_) {
        return DraggableResizableDialog(
          title: loc.feedback,
          child: ChangeNotifierProvider(
            create: (_) => ControllerFeedback(
              ServiceFeedback(),
              context.read<ControllerAuth>(),
            ),
            child: const PageFeedbackBody(),
          ),
        );
      },
    );
  }
}
