import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/backup/database_backup.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/settings.dart';
import '../../providers/customer_provider.dart';
import '../../providers/reminder_list_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_skeleton.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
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
      _showMessage('$error', isError: true);
    }
  }

  Future<void> _reloadAppData() async {
    final businessId = ref.read(currentBusinessIdProvider);
    await Future.wait([
      ref.read(customerListProvider.notifier).loadCustomers(businessId),
      ref.read(transactionListProvider.notifier).loadTransactions(businessId),
      ref.read(reminderListProvider.notifier).loadReminders(businessId),
    ]);
  }

  Future<void> _createBackup({bool shareAfter = false}) async {
    if (_working) return;
    setState(() => _working = true);
    final strings = ref.read(appStringsProvider);
    try {
      final backup = await DatabaseBackup.createBackup();
      final settings = ref.read(settingsProvider).settings;
      await ref.read(settingsProvider.notifier).loadSettings();
      await ref.read(settingsProvider.notifier).updateLastBackup(
            backup.filePath,
            backup.timestamp,
          );
      await _loadBackups();
      if (shareAfter) {
        await Share.shareXFiles(
          [XFile(backup.filePath)],
          subject: strings.t('نسخة احتياطية - تموينات الكاملي', 'Alkamly Backup'),
        );
      }
      if (mounted) {
        _showMessage(
          strings.t(
            'تم إنشاء النسخة والتحقق من سلامتها: ${backup.fileName}',
            'Verified backup created: ${backup.fileName}',
          ),
        );
      }
      // Keep reference used cleanly
      assert(settings.currencyFormat == 'YER' || settings.currencyFormat.isNotEmpty);
    } catch (error) {
      if (mounted) {
        _showMessage(
          strings.t('فشل إنشاء النسخة: $error', 'Backup failed: $error'),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _importExternalBackup() async {
    if (_working) return;
    final strings = ref.read(appStringsProvider);
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.any);
      final filePath = picked?.files.single.path;
      if (filePath == null) return;

      // Verify integrity BEFORE asking user to replace current data!
      final meta = await DatabaseBackup.verifyBackupIntegrity(filePath);
      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(strings.t('تأكيد استيراد نسخة احتياطية', 'Confirm Backup Import')),
          content: Text(
            strings.t(
              'تم فحص الملف بنجاح:\n'
              '• العملاء: ${meta.customerCount}\n'
              '• العمليات: ${meta.transactionCount}\n'
              '• الحجم: ${meta.formattedSize}\n\n'
              'سيتم حفظ نسخة أمان من البيانات الحالية تلقائياً قبل الاستبدال.',
              'File passed integrity check:\n'
              '• Customers: ${meta.customerCount}\n'
              '• Transactions: ${meta.transactionCount}\n'
              '• Size: ${meta.formattedSize}\n\n'
              'A safety snapshot of current data will be saved automatically before replacing.',
            ),
          ),
          actions: [
            AppTextButton(
              label: strings.cancel,
              onPressed: () => Navigator.pop(ctx, false),
            ),
            AppPrimaryButton(
              label: strings.t('استيراد واستعادة', 'Import & Restore'),
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      setState(() => _working = true);
      await DatabaseBackup.importBackup(filePath);
      await _reloadAppData();
      await _loadBackups();
      if (mounted) {
        _showMessage(
          strings.t('تمت استعادة البيانات بأمان', 'Data restored safely'),
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          strings.t(
            'فشل الاستيراد — لم تتغير بياناتك الحالية: $error',
            'Import failed — existing data unchanged: $error',
          ),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _restoreBackup(BackupMetadata backup) async {
    if (_working) return;
    final strings = ref.read(appStringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.t('استعادة نسخة احتياطية', 'Restore Backup')),
        content: Text(
          strings.t(
            'سيتم استبدال البيانات الحالية بهذه النسخة (${backup.customerCount} عميل، ${backup.transactionCount} عملية).\n'
            'سيتم إنشاء نسخة أمان قبل الاستعادة لضمان عدم فقدان أي بيانات عند حدوث خطأ.',
            'Current data will be replaced with this backup (${backup.customerCount} customers, ${backup.transactionCount} entries).\n'
            'A safety backup is created first to prevent data loss.',
          ),
        ),
        actions: [
          AppTextButton(
            label: strings.cancel,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          AppPrimaryButton(
            label: strings.t('استعادة', 'Restore'),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _working = true);
    try {
      await DatabaseBackup.restoreBackup(backup.filePath);
      await _reloadAppData();
      await _loadBackups();
      if (mounted) {
        _showMessage(strings.t('تمت استعادة البيانات بنجاح', 'Backup restored successfully'));
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          strings.t(
            'فشلت الاستعادة وتم الإبقاء على بياناتك الحالية: $error',
            'Restore failed; current data preserved: $error',
          ),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deleteBackup(BackupMetadata backup) async {
    final strings = ref.read(appStringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.t('حذف النسخة', 'Delete Backup')),
        content: Text('${strings.t('هل تريد حذف', 'Delete')} ${backup.fileName}؟'),
        actions: [
          AppTextButton(
            label: strings.cancel,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          AppDestructiveButton(
            label: strings.delete,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await DatabaseBackup.deleteBackup(backup.filePath);
      await _loadBackups();
      if (mounted) _showMessage(strings.t('تم حذف النسخة', 'Backup deleted'));
    } catch (error) {
      if (mounted) _showMessage('$error', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final settings = ref.watch(settingsProvider).settings;
    final lastTs = settings.lastBackupTimestamp ??
        (_backups.isNotEmpty ? _backups.first.timestamp : null);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppDrawer(currentRoute: Routes.backupRestore),
      appBar: AppBar(
        title: Text(strings.navBackup),
        actions: [
          IconButton(
            tooltip: strings.t('تحديث', 'Refresh'),
            onPressed: _working ? null : _loadBackups,
            icon: const Icon(Icons.refresh_rounded),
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
                  Row(
                    children: [
                      const Icon(Icons.shield_outlined, size: 32, color: AppColors.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.t('النسخ الاحتياطي المحلي الآمن', 'Safe Local Backup'),
                              style: AppTextStyles.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              lastTs != null
                                  ? '${strings.t('آخر نسخة:', 'Last backup:')} ${AppDateUtils.formatTimestamp(lastTs)}'
                                  : strings.t('لم يتم إنشاء نسخة بعد', 'No backup created yet'),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: lastTs != null
                                    ? AppColors.success
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryButton(
                    label: strings.t('إنشاء نسخة احتياطية الآن', 'Create Verified Backup'),
                    icon: Icons.backup_rounded,
                    fullWidth: true,
                    isLoading: _working,
                    onPressed: () => _createBackup(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppSecondaryButton(
                          label: strings.t('تصدير ومشاركة', 'Export & Share'),
                          icon: Icons.ios_share_rounded,
                          onPressed: _working ? null : () => _createBackup(shareAfter: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppSecondaryButton(
                          label: strings.t('استيراد ملف .db', 'Import .db'),
                          icon: Icons.file_open_outlined,
                          onPressed: _working ? null : _importExternalBackup,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            strings.t('النسخ المحفوظة والمفحوصة على الجهاز', 'Verified Backups on Device'),
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: 8),
          if (_loading)
            LoadingSkeleton(
              width: double.infinity,
              height: 120,
              borderRadius: BorderRadius.circular(14),
            )
          else if (_backups.isEmpty)
            EmptyState(
              icon: Icons.folder_copy_outlined,
              iconSize: 48,
              title: strings.t('لا توجد نسخ محفوظة بعد', 'No local backups yet'),
              subtitle: strings.t(
                'أنشئ نسخة لحفظ جميع العملاء والعمليات والتذكيرات',
                'Create a backup to protect customers, transactions, and reminders',
              ),
            )
          else
            ..._backups.map(
              (backup) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0x1A0284C7),
                      child: Icon(Icons.verified_outlined, color: AppColors.accent),
                    ),
                    title: Text(AppDateUtils.formatTimestamp(backup.timestamp)),
                    subtitle: Text(
                      '${backup.fileName}\n'
                      '${backup.formattedSize} • ${backup.customerCount} ${strings.customersCount} • ${backup.transactionCount} ${strings.transactionsCount}',
                      style: AppTextStyles.bodySmall,
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      enabled: !_working,
                      onSelected: (action) async {
                        if (action == 'share') {
                          await Share.shareXFiles([XFile(backup.filePath)]);
                        }
                        if (action == 'restore') await _restoreBackup(backup);
                        if (action == 'delete') await _deleteBackup(backup);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'share',
                          child: Text(strings.share),
                        ),
                        PopupMenuItem(
                          value: 'restore',
                          child: Text(strings.t('استعادة', 'Restore')),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(strings.delete, style: const TextStyle(color: AppColors.error)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            color: theme.colorScheme.surfaceContainerHighest,
            child: ListTile(
              leading: const Icon(Icons.cloud_off_rounded),
              title: Text(
                strings.t('المزامنة مع Google Drive غير مفعّلة', 'Google Drive Sync Not Configured'),
                style: AppTextStyles.titleSmall,
              ),
              subtitle: Text(
                strings.t(
                  'تتطلب بيانات اعتماد OAuth 2.0 غير مضبوطة حالياً. استخدم التصدير والاستيراد المحلي حتى يتم إعدادها (راجع docs/GOOGLE_DRIVE_BACKUP_ARCHITECTURE.md).',
                  'Requires OAuth 2.0 credentials not yet configured. Use local export/import until configured (see docs/GOOGLE_DRIVE_BACKUP_ARCHITECTURE.md).',
                ),
                style: AppTextStyles.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
