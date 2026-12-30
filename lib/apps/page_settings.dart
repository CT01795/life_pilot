import 'package:flutter/material.dart';
import 'package:life_pilot/auth/widgets_offline_access.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/service_local_data_transfer.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_choice.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_settings.dart';
import 'package:life_pilot/local_storage/widgets_device_data_export_button.dart';
import 'package:life_pilot/local_storage/widgets_device_data_export_dialog.dart';
import 'package:life_pilot/pages/home/controller_personal_export.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';
import 'package:life_pilot/subscription/subscription_quota_presentation.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';

class PageSettings extends StatefulWidget {
  const PageSettings({this.closeOnStorageChange = false, super.key});

  final bool closeOnStorageChange;

  @override
  State<PageSettings> createState() => _PageSettingsState();
}

Future<void> showDataStorageSettings(
  BuildContext context,
  ControllerAuth auth,
) => showProtectedDialog<void>(
  context: context,
  scope: captureSignedInAccountRouteScope(auth),
  builder: (_) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
      child: const PageSettings(closeOnStorageChange: true),
    ),
  ),
);

class _PageSettingsState extends State<PageSettings> {
  bool _transferring = false;
  final _export = ControllerPersonalExport();

  @override
  void dispose() {
    _export.dispose();
    super.dispose();
  }

  Future<void> _exportDevice(ControllerAuth auth) async {
    final scope = ControllerPersonalExport.scopeOf(auth);
    if (scope.storage != DataStorageLocation.local ||
        !ControllerPersonalExport.canExport(auth, scope)) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final exporter = context.read<ServiceExportPlatform>();
    await showDeviceDataExport(
      context,
      scope: (
        changes: auth,
        isCurrent: () => ControllerPersonalExport.canExport(auth, scope),
      ),
      selection: _export.deviceExcelScope,
      controller: _export,
      export: () => _export.export(
        auth: auth,
        scope: scope,
        exporter: exporter,
        loc: loc,
        skipEmptyDeviceFile: true,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ControllerAuth>().refreshSubscriptionUsage();
      }
    });
  }

  Future<void> _move({required bool upload}) async {
    if (_transferring) return;
    final auth = context.read<ControllerAuth>();
    final account = auth.currentAccount;
    if (account == null) return;
    final originalStorage = auth.preferredStorage;
    final accountScope = captureSignedInAccountRouteScope(auth);
    final dataScope = capturePersonalDataRouteScope(auth);
    final confirmationScope = (
      changes: auth,
      isCurrent: () => accountScope.isCurrent() && dataScope.isCurrent(),
    );
    bool beforeWrite() =>
        mounted && accountScope.isCurrent() && dataScope.isCurrent();
    final loc = AppLocalizations.of(context)!;
    setState(() => _transferring = true);
    try {
      final service = ServiceLocalDataTransfer();
      final hasAnswers = upload && await service.hasLocalAnswerHistory(account);
      if (!beforeWrite()) {
        return;
      }
      final policy = hasAnswers ? await service.cloudAnswerRetention() : null;
      if (!beforeWrite()) {
        return;
      }
      final omitAnswers = policy != null && policy['days'] == 0;
      final confirmed =
          await showProtectedDialog<bool>(
            context: context,
            scope: confirmationScope,
            builder: (dialogContext) => AlertDialog(
              title: Text(
                upload ? loc.dataUploadToCloudAction : loc.dataMoveToLocal,
              ),
              content: Text(
                upload
                    ? '${loc.dataUploadToCloudConfirm}${omitAnswers ? '\n\n${loc.cloudZeroHistoryTransferWarning}' : ''}'
                    : loc.dataMoveToLocalConfirm,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(loc.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(loc.confirm),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed || !beforeWrite()) {
        return;
      }
      final result = upload
          ? await service.uploadLocalToCloud(
              account,
              allowOmittingAnswers: omitAnswers,
            )
          : await service.moveCloudToLocal(account);
      if (!beforeWrite()) return;
      if (!upload && result.succeeded) {
        await auth.setPreferredStorage(DataStorageLocation.local);
      } else if (upload && result.succeeded) {
        await auth.setPreferredStorage(DataStorageLocation.cloud);
      }
      if (!mounted || !accountScope.isCurrent()) return;
      if (result.succeeded) {
        AppNavigator.showSnackBar(
          upload
              ? (result.omittedAnswers > 0
                    ? loc.cloudHistoryOmitted(result.omittedAnswers)
                    : loc.dataUploadToCloudSuccess)
              : loc.dataMoveToLocalSuccess,
        );
        if (widget.closeOnStorageChange) {
          final route = ModalRoute.of(context);
          if (route?.isActive == true) route!.navigator?.removeRoute(route);
        }
        return;
      }
      final friendlyMessage = upload
          ? _uploadFailureMessage(loc, result.failureReason)
          : result.failureReason == 'cloud_delete_unconfirmed_local_copy_kept'
          ? loc.cloudDeleteUnconfirmedLocalCopyKept
          : loc.dataMoveToLocalFailed;
      final rawReason = result.failureReason?.trim();
      if (upload && auth.preferredStorage == originalStorage) {
        final resource =
            _uploadQuotaPattern.firstMatch(rawReason ?? '')?.group(1) ??
            cloudQuotaResource(rawReason);
        if (resource != null &&
            await showCloudQuotaGuidance(
              context,
              message: friendlyMessage,
              resource: resource,
            )) {
          return;
        }
      }
      await showProtectedDialog<void>(
        context: context,
        scope: confirmationScope,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            upload ? loc.dataUploadToCloudFailed : loc.dataMoveToLocalFailed,
          ),
          content: SingleChildScrollView(
            child: SelectableText(
              rawReason == null || rawReason.isEmpty
                  ? friendlyMessage
                  : '$friendlyMessage\n\n$rawReason',
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(loc.close),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted && accountScope.isCurrent()) {
        AppNavigator.showErrorBar(
          upload ? loc.dataUploadToCloudFailed : loc.dataMoveToLocalFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _transferring = false);
    }
  }

  String _uploadFailureMessage(AppLocalizations loc, String? reason) {
    if (reason?.contains('answer_history_omission_confirmation_required') ==
        true) {
      return loc.cloudZeroHistoryTransferWarning;
    }
    final match = _uploadQuotaPattern.firstMatch(reason ?? '');
    if (match == null) {
      final message = reason == null
          ? ''
          : subscriptionErrorMessage(loc, reason);
      return message.isEmpty ? loc.dataUploadToCloudFailed : message;
    }
    return loc.dataUploadQuotaExceeded(
      subscriptionResourceLabel(loc, match.group(1)!),
      parseIntValue(match.group(2)),
      parseIntValue(match.group(3)),
      parseIntValue(match.group(4)),
    );
  }

  static final _uploadQuotaPattern = RegExp(
    r'local_upload_quota_exceeded:([^:]+):(\d+):(\d+):(\d+)',
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final auth = context.watch<ControllerAuth>();
    return WidgetsDataStorageSettings(
      location: auth.preferredStorage,
      header: Text(
        loc.dataStorageTitle,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      transferChoice: DataStorageChoice(
        value: auth.preferredStorage,
        localEnabled:
            auth.preferredStorage == DataStorageLocation.local ||
            auth.canUseLocalStorage,
        localSubscriptionActive:
            auth.isSysAdmin ||
            auth.hasActiveLocalSubscription ||
            auth.hasLocalFreePlan,
        localPromotionAccess:
            !auth.isSysAdmin &&
            auth.quotaFreePeriodActive &&
            !auth.hasActiveLocalSubscription,
        onChanged: auth.isAnonymous || _transferring
            ? null
            : (value) {
                if (value == auth.preferredStorage) return;
                if (value == DataStorageLocation.local &&
                    !auth.canUseLocalStorage) {
                  AppNavigator.showErrorBar(loc.localAccessRequired);
                  return;
                }
                _move(upload: value == DataStorageLocation.cloud);
              },
      ),
      enrollment: const OfflineEnrollmentTile(),
      deviceExport: auth.preferredStorage == DataStorageLocation.local
          ? WidgetsDeviceDataExportButton(
              exportState: _export,
              onExport:
                  _transferring ||
                      !ControllerPersonalExport.canExport(
                        auth,
                        ControllerPersonalExport.scopeOf(auth),
                      )
                  ? null
                  : () => _exportDevice(auth),
            )
          : null,
      cleanup: const SubscriptionDataCleanup(embedded: true),
      transferring: _transferring,
    );
  }
}
