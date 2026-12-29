import 'dart:io';
import 'package:alkamly_ledger/core/services/share_service.dart';
import 'package:alkamly_ledger/core/utils/backup/database_backup.dart';
import 'package:alkamly_ledger/data/datasources/local/database/migrations/migration_v1.dart';
import 'package:alkamly_ledger/domain/entities/customer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Alkamly SQLite ledger math & triggers', () {
    late Directory tempDir;
    late String dbPath;
    late Database db;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('alkamly_ledger_test_');
      dbPath = p.join(tempDir.path, 'alkamly_test.db');
      db = await openDatabase(
        dbPath,
        version: 1,
        onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: (d, _) async => MigrationV1.execute(d),
      );
    });

    tearDown(() async {
      if (db.isOpen) await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    Future<int> insertCustomer(String name) async {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return db.insert('customers', {
        'business_id': 1,
        'name': name,
        'opening_balance': 0.0,
        'opening_balance_type': 'CREDIT',
        'current_balance': 0.0,
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }

    Future<void> insertTx({
      required int customerId,
      required String type,
      required double amount,
    }) async {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await db.insert('transactions', {
        'business_id': 1,
        'customer_id': customerId,
        'transaction_type': type,
        'amount': amount,
        'transaction_date': now,
        'is_deleted': 0,
        'created_at': now,
        'updated_at': now,
      });
    }

    Future<double> readBalance(int customerId) async {
      final rows = await db.query(
        'customers',
        columns: ['current_balance'],
        where: 'id = ?',
        whereArgs: [customerId],
      );
      return (rows.first['current_balance'] as num).toDouble();
    }

    test('partial payment updates customer balance accurately', () async {
      final cid = await insertCustomer('أحمد');
      await insertTx(customerId: cid, type: 'CREDIT', amount: 5000);
      await insertTx(customerId: cid, type: 'DEBIT', amount: 2000);
      expect(await readBalance(cid), 3000.0);
    });

    test('full payment settles balance to zero', () async {
      final cid = await insertCustomer('سالم');
      await insertTx(customerId: cid, type: 'CREDIT', amount: 5000);
      await insertTx(customerId: cid, type: 'DEBIT', amount: 2000);
      await insertTx(customerId: cid, type: 'DEBIT', amount: 3000);
      final bal = await readBalance(cid);
      expect(bal, 0.0);

      final entity = Customer(
        id: cid,
        businessId: 1,
        name: 'سالم',
        currentBalance: bal,
        createdAt: 0,
        updatedAt: 0,
      );
      expect(entity.isSettled, isTrue);
      expect(entity.hasOutstanding, isFalse);
      expect(entity.hasCredit, isFalse);
    });

    test('multi-transaction and overpayment compute credit balance', () async {
      final cid = await insertCustomer('محمد');
      await insertTx(customerId: cid, type: 'CREDIT', amount: 1500);
      await insertTx(customerId: cid, type: 'CREDIT', amount: 2500);
      await insertTx(customerId: cid, type: 'DEBIT', amount: 1000);
      await insertTx(customerId: cid, type: 'DEBIT', amount: 3500);
      expect(await readBalance(cid), -500.0);

      final entity = Customer(
        id: cid,
        businessId: 1,
        name: 'محمد',
        currentBalance: -500.0,
        createdAt: 0,
        updatedAt: 0,
      );
      expect(entity.hasCredit, isTrue);
      expect(entity.absoluteBalance, 500.0);
    });

    test('data persists after close/reopen and passes backup integrity check', () async {
      final cid = await insertCustomer('خالد');
      await insertTx(customerId: cid, type: 'CREDIT', amount: 7500);
      await insertTx(customerId: cid, type: 'DEBIT', amount: 2500);
      await db.close();

      // Reopen fresh connection
      db = await openDatabase(dbPath);
      expect(await readBalance(cid), 5000.0);
      await db.close();

      final meta = await DatabaseBackup.verifyBackupIntegrity(dbPath);
      expect(meta.customerCount, 1);
      expect(meta.transactionCount, 2);
      expect(meta.databaseVersion, 1);

      // Reopen so tearDown works cleanly
      db = await openDatabase(dbPath);
    });

    test('verifyBackupIntegrity rejects corrupted non-SQLite file', () async {
      final badPath = p.join(tempDir.path, 'corrupt.db');
      await File(badPath).writeAsString('not a sqlite database');
      expect(
        () => DatabaseBackup.verifyBackupIntegrity(badPath),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('ShareService Yemen phone normalization', () {
    test('normalizes common Yemen formats for wa.me', () {
      expect(ShareService.normalizeWhatsAppPhone('771234567'), '967771234567');
      expect(ShareService.normalizeWhatsAppPhone('0771234567'), '967771234567');
      expect(ShareService.normalizeWhatsAppPhone('+967 771-234-567'), '967771234567');
      expect(ShareService.normalizeWhatsAppPhone('00967771234567'), '967771234567');
      expect(ShareService.normalizeWhatsAppPhone('123'), isNull);
      expect(ShareService.normalizeWhatsAppPhone(null), isNull);
    });
  });
}
