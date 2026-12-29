import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'data/datasources/local/database/app_database.dart';
import 'core/utils/backup/database_backup.dart';
import 'data/repositories/settings_repository_impl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Create the local SQLite database before the first screen is shown.
  await AppDatabase().database;

  // Run interval-based local backup when the app is opened.
  final settingsRepository = SettingsRepositoryImpl();
  final settingsResult = await settingsRepository.getSettings();
  await settingsResult.fold(
    (_) async {},
    (settings) async {
      if (settings.needsBackup) {
        try {
          final backup = await DatabaseBackup.createBackup();
          await settingsRepository.updateSettings(
            settings.copyWith(
              lastBackupPath: backup.filePath,
              lastBackupTimestamp: backup.timestamp,
            ),
          );
        } catch (_) {
          // A backup failure must not prevent the ledger from opening.
        }
      }
    },
  );

  runApp(
    const ProviderScope(
      child: AlkamlyApp(),
    ),
  );
}
