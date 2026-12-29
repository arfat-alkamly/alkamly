import 'package:flutter/material.dart';

import '../../../core/utils/backup/database_backup.dart';
import '../../../domain/entities/settings.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  List<BackupMetadata> _backups = const [];
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    try {
      final backups = await DatabaseBackup.getAvailableBackups();
      if (!mounted) return;
      setState(() {
        _backups = backups;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('تعذّر تحميل النسخ الاحتياطية: $error', isError: true);
    }
  }

  Future<void> _createBackup() async {
    setState(() => _working = true);
    try {
      final backup = await DatabaseBackup.createBackup();
      await _loadBackups();
      if (mounted) {
        _showMessage('تم إنشاء النسخة: ${backup.fileName}');
      }
    } catch (error) {
      if (mounted) _showMessage('فشل إنشاء النسخة: $error', isError: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _restoreBackup(BackupMetadata backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('استعادة نسخة احتياطية'),
        content: Text(
          'سيتم استبدال البيانات الحالية ببيانات النسخة ${backup.fileName}. '
          'أنشئ نسخة جديدة أولاً إذا أردت الاحتفاظ بالحالة الحالية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _working = true);
    try {
      // Preserve the current state before replacing the database.
      await DatabaseBackup.createBackup();
      await DatabaseBackup.restoreBackup(backup.filePath);
      await _loadBackups();
      if (mounted) _showMessage('تمت استعادة البيانات بنجاح');
    } catch (error) {
      if (mounted) _showMessage('فشلت الاستعادة: $error', isError: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deleteBackup(BackupMetadata backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف النسخة'),
        content: Text('هل تريد حذف ${backup.fileName}؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await DatabaseBackup.deleteBackup(backup.filePath);
      await _loadBackups();
      if (mounted) _showMessage('تم حذف النسخة');
    } catch (error) {
      if (mounted) _showMessage('تعذّر حذف النسخة: $error', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  String _formatDate(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('النسخ الاحتياطي والاستعادة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _working ? null : _loadBackups,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.shield_outlined, size: 34),
                  const SizedBox(height: 12),
                  Text(
                    'حافظ على بيانات تموينات الكاملي',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'أنشئ نسخة محلية من العملاء والديون والسدادات وسجل العمليات. '
                    'التطبيق يعمل دون اتصال بالإنترنت.',
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _working ? null : _createBackup,
                      icon: _working
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.backup),
                      label: const Text('إنشاء نسخة الآن'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'النسخ المحفوظة على الجهاز',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_backups.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: Text('لا توجد نسخ احتياطية بعد')),
              ),
            )
          else
            ..._backups.map(
              (backup) => Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.insert_drive_file_outlined),
                  ),
                  title: Text(_formatDate(backup.timestamp)),
                  subtitle: Text(
                    '${backup.fileName}\n'
                    '${backup.fileSize.toStringAsFixed(2)} MB · '
                    '${backup.customerCount} عميل · '
                    '${backup.transactionCount} عملية',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    enabled: !_working,
                    onSelected: (action) {
                      if (action == 'restore') _restoreBackup(backup);
                      if (action == 'delete') _deleteBackup(backup);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'restore',
                        child: Text('استعادة'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('حذف'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'ملاحظة: النسخ الحالية محفوظة داخل مساحة التطبيق الخاصة. '
            'النسخ إلى Google Drive سيتم إضافتها كمرحلة منفصلة بعد إتمام واختبار النسخ المحلي.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
