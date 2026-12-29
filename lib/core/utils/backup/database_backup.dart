import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../../domain/entities/settings.dart';
import '../../../data/datasources/local/database/app_database.dart';

/// Utility class for safe local SQLite backup, export, integrity verification, and atomic restore.
class DatabaseBackup {
  DatabaseBackup._();

  static const List<String> requiredTables = [
    'businesses',
    'customers',
    'transactions',
    'reminders',
    'settings',
  ];

  /// Validates that [filePath] is a readable SQLite DB passing PRAGMA integrity_check
  /// and containing all required Alkamly tables. Returns its metadata.
  static Future<BackupMetadata> verifyBackupIntegrity(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw const FormatException('ملف النسخة الاحتياطية غير موجود');
    }
    final length = await file.length();
    if (length == 0) {
      throw const FormatException('ملف النسخة الاحتياطية فارغ');
    }

    // Check SQLite header magic bytes ("SQLite format 3\0")
    final headerBytes = await file.openRead(0, 16).fold<List<int>>(
          <int>[],
          (prev, chunk) => prev..addAll(chunk),
        );
    final header = String.fromCharCodes(headerBytes.take(15));
    if (header != 'SQLite format 3') {
      throw const FormatException('الملف المختار ليس قاعدة بيانات SQLite صالحة');
    }

    Database? backupDb;
    try {
      backupDb = await openDatabase(filePath, readOnly: true);

      final integrityRows = await backupDb.rawQuery('PRAGMA integrity_check');
      final integrityStatus =
          integrityRows.isNotEmpty ? integrityRows.first.values.first?.toString() : null;
      if (integrityStatus?.toLowerCase() != 'ok') {
        throw FormatException('فشل فحص سلامة قاعدة البيانات: $integrityStatus');
      }

      final tableRows = await backupDb.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'",
      );
      final tableNames = tableRows.map((r) => r['name']?.toString() ?? '').toSet();
      for (final required in requiredTables) {
        if (!tableNames.contains(required)) {
          throw FormatException('النسخة لا تحتوي على الجدول المطلوب: $required');
        }
      }

      final customerCount = Sqflite.firstIntValue(
            await backupDb.rawQuery('SELECT COUNT(*) FROM customers WHERE is_active = 1'),
          ) ??
          0;
      final transactionCount = Sqflite.firstIntValue(
            await backupDb.rawQuery('SELECT COUNT(*) FROM transactions WHERE is_deleted = 0'),
          ) ??
          0;
      final invoiceCount = tableNames.contains('invoices')
          ? (Sqflite.firstIntValue(
                await backupDb.rawQuery('SELECT COUNT(*) FROM invoices WHERE is_deleted = 0'),
              ) ??
              0)
          : 0;
      final version = await backupDb.getVersion();

      final fileName = path.basename(filePath);
      final timestampStr = fileName
          .replaceAll('alkamly_backup_', '')
          .replaceAll('alkamly_safety_', '')
          .replaceAll('.db', '');
      final timestamp = int.tryParse(timestampStr) ??
          (await file.lastModified()).millisecondsSinceEpoch ~/ 1000;

      return BackupMetadata(
        fileName: fileName,
        filePath: filePath,
        timestamp: timestamp,
        databaseVersion: version,
        customerCount: customerCount,
        transactionCount: transactionCount,
        invoiceCount: invoiceCount,
        fileSize: length / (1024 * 1024),
      );
    } finally {
      await backupDb?.close();
    }
  }

  /// Creates a consistent, integrity-verified local backup inside app storage.
  static Future<BackupMetadata> createBackup({String prefix = 'alkamly_backup_'}) async {
    final dbPath = await AppDatabase().getDatabasePath();
    final dbFile = File(dbPath);
    if (!await dbFile.exists()) {
      throw Exception('Database file not found');
    }

    final backupDir = await _getBackupDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final fileName = '$prefix$timestamp.db';
    final backupPath = path.join(backupDir.path, fileName);

    // Flush WAL if active, close DB cleanly before copying bytes.
    try {
      final db = await AppDatabase().database;
      await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
    } catch (_) {}

    await AppDatabase().close();
    try {
      await dbFile.copy(backupPath);
    } finally {
      await AppDatabase().database;
    }

    try {
      return await verifyBackupIntegrity(backupPath);
    } catch (_) {
      final bad = File(backupPath);
      if (await bad.exists()) await bad.delete();
      rethrow;
    }
  }

  /// Restores database atomically from [backupFilePath] with rollback on any error.
  static Future<BackupMetadata> restoreBackup(String backupFilePath) async {
    // 1. Validate candidate backup BEFORE touching live database.
    final verified = await verifyBackupIntegrity(backupFilePath);

    final dbPath = await AppDatabase().getDatabasePath();
    final dbFile = File(dbPath);
    final tempTarget = '$dbPath.restore_tmp';

    // 2. Keep a safety snapshot of current data in memory/temp file.
    File? safetyCopy;
    if (await dbFile.exists()) {
      final backupDir = await _getBackupDirectory();
      final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      safetyCopy = File(path.join(backupDir.path, 'alkamly_safety_$ts.db'));
      await AppDatabase().close();
      await dbFile.copy(safetyCopy.path);
    } else {
      await AppDatabase().close();
    }

    try {
      // 3. Copy candidate to temp file first, remove stale SQLite journals, then swap.
      await File(backupFilePath).copy(tempTarget);
      await _deleteSidecars(dbPath);
      if (await dbFile.exists()) {
        await dbFile.delete();
      }
      await File(tempTarget).rename(dbPath);

      // 4. Re-open and confirm live DB responds cleanly.
      final reopened = await AppDatabase().database;
      await reopened.rawQuery('SELECT COUNT(*) FROM customers');
      return verified;
    } catch (e) {
      // 5. Roll back to safety copy so no existing data is lost.
      await AppDatabase().close();
      await _deleteSidecars(dbPath);
      final tmp = File(tempTarget);
      if (await tmp.exists()) await tmp.delete();
      if (safetyCopy != null && await safetyCopy.exists()) {
        await safetyCopy.copy(dbPath);
      }
      await AppDatabase().database;
      rethrow;
    }
  }

  /// Imports an external `.db` file chosen by the user, validates integrity,
  /// restores safely with rollback, and stores a copy in the backups folder.
  static Future<BackupMetadata> importBackup(String externalFilePath) async {
    // Validate first before copying or replacing anything.
    await verifyBackupIntegrity(externalFilePath);

    final backupDir = await _getBackupDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final stagedPath = path.join(backupDir.path, 'alkamly_backup_$ts.db');
    await File(externalFilePath).copy(stagedPath);

    try {
      return await restoreBackup(stagedPath);
    } catch (_) {
      final staged = File(stagedPath);
      if (await staged.exists()) await staged.delete();
      rethrow;
    }
  }

  static Future<void> _deleteSidecars(String dbPath) async {
    for (final suffix in ['-wal', '-shm', '-journal']) {
      final f = File('$dbPath$suffix');
      if (await f.exists()) {
        await f.delete();
      }
    }
  }

  /// Lists valid local backups sorted newest first.
  static Future<List<BackupMetadata>> getAvailableBackups() async {
    final backupDir = await _getBackupDirectory();
    if (!await backupDir.exists()) return [];

    final backups = <BackupMetadata>[];
    await for (final entity in backupDir.list()) {
      if (entity is File && entity.path.endsWith('.db')) {
        try {
          final meta = await verifyBackupIntegrity(entity.path);
          backups.add(meta);
        } catch (_) {
          // Skip invalid or corrupted backup files
          continue;
        }
      }
    }

    backups.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return backups;
  }

  static Future<void> deleteBackup(String backupFilePath) async {
    final file = File(backupFilePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Future<Directory> _getBackupDirectory() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(path.join(documentsDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }
}
