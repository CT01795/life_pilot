import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_choice.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_settings.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  testWidgets(
    'storage header is read only and transfer keeps existing action',
    (tester) async {
      final moves = <DataStorageLocation>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WidgetsDataStorageSettings(
              location: DataStorageLocation.cloud,
              transferChoice: DataStorageChoice(
                value: DataStorageLocation.cloud,
                onChanged: moves.add,
              ),
              cleanup: const Text('Existing cleanup'),
            ),
          ),
        ),
      );
      expect(find.text(loc.storageSettingsCurrentLocation), findsOneWidget);
      expect(find.text(loc.storageSettingsDeviceExportOnly), findsOneWidget);
      final stateLabel = find.text(loc.dataStorageCloud).first;
      await tester.tap(stateLabel);
      expect(moves, isEmpty);
      final target = find.widgetWithText(ListTile, loc.dataStorageLocal);
      await tester.scrollUntilVisible(target, 160);
      await tester.tap(target);
      expect(moves, [DataStorageLocation.local]);
      await tester.scrollUntilVisible(find.text('Existing cleanup'), 160);
      expect(find.text(loc.storageSettingsCleanupDescription), findsOneWidget);
    },
  );

  testWidgets('PIN shows device export and cleanup but no transfer control', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: WidgetsDataStorageSettings(
            location: DataStorageLocation.local,
            pinOffline: true,
            deviceExport: Text('Local export'),
            cleanup: Text('Existing cleanup'),
          ),
        ),
      ),
    );
    expect(find.text(loc.storageSettingsCurrentLocation), findsOneWidget);
    expect(find.text(loc.dataStorageLocal), findsOneWidget);
    expect(find.text('Local export'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(loc.storageSettingsReconnectToTransfer),
      100,
    );
    expect(find.byType(DataStorageChoice), findsNothing);
    expect(find.text(loc.dataStorageCloud), findsNothing);
    await tester.scrollUntilVisible(find.text('Existing cleanup'), 100);
    expect(tester.takeException(), isNull);
  });
}
