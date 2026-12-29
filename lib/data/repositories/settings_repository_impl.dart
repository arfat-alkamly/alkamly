import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/errors/failures.dart';
import '../../core/utils/backup/database_backup.dart';
import '../../domain/entities/settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  static const _keyLanguage = 'app_language';
  static const _keyTheme = 'app_theme';
  static const _keyDateFormat = 'date_format';
  static const _keyCurrencyFormat = 'currency_format';
  static const _keyAutoBackupEnabled = 'auto_backup_enabled';
  static const _keyAutoBackupInterval = 'auto_backup_interval';
  static const _keyLastBackupPath = 'last_backup_path';
  static const _keyLastBackupTimestamp = 'last_backup_timestamp';

  String _profileKey(int id, String field) => 'business_${id}_$field';

  @override
  Future<Either<Failure, AppSettings>> getSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return Right(
        AppSettings(
          language: prefs.getString(_keyLanguage) ?? 'ar',
          theme: prefs.getString(_keyTheme) ?? 'system',
          dateFormat: prefs.getString(_keyDateFormat) ?? 'dd/MM/yyyy',
          currencyFormat: prefs.getString(_keyCurrencyFormat) ?? 'YER',
          autoBackupEnabled: prefs.getBool(_keyAutoBackupEnabled) ?? false,
          autoBackupIntervalDays: prefs.getInt(_keyAutoBackupInterval) ?? 7,
          lastBackupPath: prefs.getString(_keyLastBackupPath),
          lastBackupTimestamp: prefs.getInt(_keyLastBackupTimestamp),
        ),
      );
    } catch (error) {
      return Left(CacheFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateSettings(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLanguage, settings.language);
      await prefs.setString(_keyTheme, settings.theme);
      await prefs.setString(_keyDateFormat, settings.dateFormat);
      await prefs.setString(_keyCurrencyFormat, 'YER');
      await prefs.setBool(_keyAutoBackupEnabled, settings.autoBackupEnabled);
      await prefs.setInt(_keyAutoBackupInterval, settings.autoBackupIntervalDays);
      if (settings.lastBackupPath != null) {
        await prefs.setString(_keyLastBackupPath, settings.lastBackupPath!);
      }
      if (settings.lastBackupTimestamp != null) {
        await prefs.setInt(_keyLastBackupTimestamp, settings.lastBackupTimestamp!);
      }
      return const Right(null);
    } catch (error) {
      return Left(CacheFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> resetSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        _keyLanguage,
        _keyTheme,
        _keyDateFormat,
        _keyCurrencyFormat,
        _keyAutoBackupEnabled,
        _keyAutoBackupInterval,
        _keyLastBackupPath,
        _keyLastBackupTimestamp,
      ]) {
        await prefs.remove(key);
      }
      return const Right(null);
    } catch (error) {
      return Left(CacheFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, BackupMetadata>> createBackup() async {
    try {
      final backup = await DatabaseBackup.createBackup();
      final current = await getSettings();
      await current.fold(
        (_) async {},
        (settings) async {
          await updateSettings(
            settings.copyWith(
              lastBackupPath: backup.filePath,
              lastBackupTimestamp: backup.timestamp,
            ),
          );
        },
      );
      return Right(backup);
    } catch (error) {
      return Left(DatabaseFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> restoreBackup(String backupFilePath) async {
    try {
      await DatabaseBackup.restoreBackup(backupFilePath);
      return const Right(null);
    } catch (error) {
      return Left(DatabaseFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<BackupMetadata>>> getAvailableBackups() async {
    try {
      return Right(await DatabaseBackup.getAvailableBackups());
    } catch (error) {
      return Left(DatabaseFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteBackup(String backupFilePath) async {
    try {
      await DatabaseBackup.deleteBackup(backupFilePath);
      return const Right(null);
    } catch (error) {
      return Left(DatabaseFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, ExportResult>> exportToCSV({
    required int businessId,
    required String dataType,
    int? startDate,
    int? endDate,
  }) async {
    return const Left(DatabaseFailure(
      message: 'Data export is outside the Alkamly debt-ledger scope.',
    ));
  }

  @override
  Future<Either<Failure, ExportResult>> exportToExcel({
    required int businessId,
    required String dataType,
    int? startDate,
    int? endDate,
  }) async {
    return const Left(DatabaseFailure(
      message: 'Data export is outside the Alkamly debt-ledger scope.',
    ));
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> getBusinessProfile(
    int businessId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return Right({
        'name': prefs.getString(_profileKey(businessId, 'name')) ?? 'تموينات الكاملي',
        'address': prefs.getString(_profileKey(businessId, 'address')) ?? '',
        'phone': prefs.getString(_profileKey(businessId, 'phone')) ?? '',
        'email': prefs.getString(_profileKey(businessId, 'email')) ?? '',
        'gst': prefs.getString(_profileKey(businessId, 'gst')) ?? '',
        'logo': prefs.getString(_profileKey(businessId, 'logo')) ?? '',
      });
    } catch (error) {
      return Left(CacheFailure(message: error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateBusinessProfile(
    int businessId,
    Map<String, dynamic> profile,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final entry in profile.entries) {
        final key = _profileKey(businessId, entry.key);
        final value = entry.value;
        if (value is String) await prefs.setString(key, value);
      }
      return const Right(null);
    } catch (error) {
      return Left(CacheFailure(message: error.toString()));
    }
  }
}
