import 'package:flutter/material.dart';

import 'controller_family_handbook.dart';
import 'model_family_handbook.dart';
import 'repository_family_vault.dart';

/// The handbook's own storage controls. No dependency on app-wide storage.
class WidgetsFamilyStoragePanel extends StatelessWidget {
  const WidgetsFamilyStoragePanel({
    super.key,
    required this.location,
    required this.target,
    required this.status,
    required this.availability,
    required this.deviceCopy,
    required this.onMove,
    required this.onOpenCloud,
    this.opening = false,
  });

  final FamilyStorage location, target;
  final FamilyHandbookStorageStatus status;
  final FamilyHandbookMoveAvailability availability;
  final bool deviceCopy;
  final VoidCallback onMove;
  final VoidCallback onOpenCloud;
  final bool opening;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final offerCloud =
        availability == FamilyHandbookMoveAvailability.openCloudInstead;
    final statusText = switch (status) {
      FamilyHandbookStorageStatus.checking => '正在確認儲存位置…',
      FamilyHandbookStorageStatus.readFailed => '目前位置尚未確認',
      _ => location == FamilyStorage.cloud ? '雲端（加密）' : '此裝置（加密）',
    };
    final hint = deviceCopy
        ? '這是獨立的本機副本，不會隨原手冊或其他模組搬移。'
        : switch (availability) {
            FamilyHandbookMoveAvailability.unlockRequired => '先解鎖手冊，再切換儲存位置。',
            FamilyHandbookMoveAvailability.signInRequired =>
              '如需搬移手冊，請連線登入後在本手冊內操作。',
            _ => null,
          };
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: offerCloud
              ? [
                  Text('已有雲端手冊', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text('請用文件密碼開啟，不會搬移資料。'),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.icon(
                      onPressed: opening ? null : onOpenCloud,
                      icon: const Icon(Icons.cloud_outlined),
                      label: Text(opening ? '正在開啟…' : '開啟雲端手冊'),
                    ),
                  ),
                ]
              : [
                  Text('手冊儲存位置', style: theme.textTheme.titleMedium),
                  Text(statusText, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text('與行事曆、記帳等其他資料的儲存設定分開。'),
                  if (hint != null) Text(hint),
                  if (!deviceCopy &&
                      availability !=
                          FamilyHandbookMoveAvailability.signInRequired &&
                      availability !=
                          FamilyHandbookMoveAvailability.openCloudInstead) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed:
                            availability == FamilyHandbookMoveAvailability.ready
                            ? onMove
                            : null,
                        icon: const Icon(Icons.swap_horiz),
                        label: Text(
                          target == FamilyStorage.cloud
                              ? '手冊切換至雲端'
                              : '手冊切換至此裝置',
                        ),
                      ),
                    ),
                  ],
                ],
        ),
      ),
    );
  }
}
