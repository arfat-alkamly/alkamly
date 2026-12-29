import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/navigation/app_routes.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsState = ref.watch(settingsProvider);
    final settings = settingsState.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
      ),
      body: ListView(
        children: [
          // Language Section
          _SectionHeader(title: 'التفضيلات'),
          _SettingsTile(
            icon: Icons.language,
            title: 'اللغة',
            subtitle: _getLanguageName(settings.language),
            onTap: () => _showLanguageDialog(context),
          ),
          _SettingsTile(
            icon: Icons.palette,
            title: 'المظهر',
            subtitle: _getThemeName(settings.theme),
            onTap: () => _showThemeDialog(context),
          ),
          _SettingsTile(
            icon: Icons.currency_exchange,
            title: 'العملة',
            subtitle: 'YER - الريال اليمني',
            onTap: () => _showCurrencyDialog(context),
          ),

          const Divider(height: 32),

          // Backup & Data Section
          _SectionHeader(title: 'النسخ الاحتياطي والبيانات'),
          _SettingsTile(
            icon: Icons.backup,
            title: 'النسخ الاحتياطي والاستعادة',
            subtitle: 'إدارة النسخ الاحتياطية',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pushNamed(context, Routes.backupRestore);
            },
          ),
          _SettingsTile(
            icon: Icons.file_download,
            title: 'تصدير البيانات',
            subtitle: 'تصدير إلى CSV أو Excel',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pushNamed(context, Routes.exportData);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.backup_outlined),
            title: const Text('نسخ احتياطي تلقائي'),
            subtitle: Text(
              settings.autoBackupEnabled
                  ? 'كل ${settings.autoBackupIntervalDays} أيام'
                  : 'متوقف',
            ),
            value: settings.autoBackupEnabled,
            onChanged: (value) {
              ref.read(settingsProvider.notifier).toggleAutoBackup(value);
            },
          ),

          if (settings.autoBackupEnabled)
            _SettingsTile(
              icon: Icons.schedule,
              title: 'تكرار النسخ',
              subtitle: '${settings.autoBackupIntervalDays} days',
              onTap: () => _showBackupIntervalDialog(context),
            ),

          const Divider(height: 32),

          // Business Section
          _SectionHeader(title: 'المحل'),
          _SettingsTile(
            icon: Icons.business,
            title: 'بيانات المحل',
            subtitle: 'إدارة بيانات المحل',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pushNamed(context, Routes.businessProfile);
            },
          ),

          const Divider(height: 32),

          // Help & Support Section
          _SectionHeader(title: 'المساعدة والدعم'),
          _SettingsTile(
            icon: Icons.help,
            title: 'مركز المساعدة',
            subtitle: 'المساعدة والدعم',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: Implement help center
            },
          ),
          _SettingsTile(
            icon: Icons.feedback,
            title: 'إرسال ملاحظات',
            subtitle: 'شارك رأيك',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // TODO: Use FeedbackService
            },
          ),
          _SettingsTile(
            icon: Icons.info,
            title: 'حول التطبيق',
            subtitle: 'إصدار التطبيق $_appVersion',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pushNamed(context, Routes.about);
            },
          ),

          const SizedBox(height: 32),

          // Footer
          Center(
            child: Text(
              'تموينات الكاملي · Alkamly',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'الإصدار $_appVersion',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _getLanguageName(String code) {
    switch (code) {
      case 'en':
        return 'English';
      case 'ar':
        return 'العربية';
      default:
        return code;
    }
  }

  String _getThemeName(String theme) {
    switch (theme) {
      case 'light':
        return 'فاتح';
      case 'dark':
        return 'داكن';
      case 'system':
        return 'حسب الجهاز';
      default:
        return theme;
    }
  }

  Future<void> _showLanguageDialog(BuildContext context) async {
    final currentLanguage = ref.read(settingsProvider).settings.language;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اختر اللغة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('العربية'),
              value: 'ar',
              groupValue: currentLanguage,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<String>(
              title: const Text('English'),
              value: 'en',
              groupValue: currentLanguage,
              onChanged: (value) => Navigator.pop(context, value),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      await ref.read(settingsProvider.notifier).updateLanguage(selected);
    }
  }

  Future<void> _showThemeDialog(BuildContext context) async {
    final settingsState = ref.read(settingsProvider);
    final currentTheme = settingsState.settings.theme;

    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اختر المظهر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('فاتح'),
              value: 'light',
              groupValue: currentTheme,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<String>(
              title: const Text('داكن'),
              value: 'dark',
              groupValue: currentTheme,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<String>(
              title: const Text('حسب الجهاز'),
              value: 'system',
              groupValue: currentTheme,
              onChanged: (value) => Navigator.pop(context, value),
            ),
          ],
        ),
      ),
    );

    if (selected != null && mounted) {
      await ref.read(settingsProvider.notifier).updateTheme(selected);
    }
  }

  Future<void> _showCurrencyDialog(BuildContext context) async {
    final settingsState = ref.read(settingsProvider);
    final currentCurrency = settingsState.settings.currencyFormat;

    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('عملة الحساب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('YER (ر.ي) - الريال اليمني'),
              value: 'YER',
              groupValue: currentCurrency,
              onChanged: (value) => Navigator.pop(context, value),
            ),
          ],
        ),
      ),
    );

    if (selected != null && mounted) {
      await ref.read(settingsProvider.notifier).updateCurrency(selected);
    }
  }

  Future<void> _showBackupIntervalDialog(BuildContext context) async {
    final settingsState = ref.read(settingsProvider);
    final currentInterval = settingsState.settings.autoBackupIntervalDays;

    final selected = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تكرار النسخ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<int>(
              title: const Text('يومي'),
              value: 1,
              groupValue: currentInterval,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<int>(
              title: const Text('Every 3 days'),
              value: 3,
              groupValue: currentInterval,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<int>(
              title: const Text('أسبوعي'),
              value: 7,
              groupValue: currentInterval,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<int>(
              title: const Text('Every 2 weeks'),
              value: 14,
              groupValue: currentInterval,
              onChanged: (value) => Navigator.pop(context, value),
            ),
            RadioListTile<int>(
              title: const Text('شهري'),
              value: 30,
              groupValue: currentInterval,
              onChanged: (value) => Navigator.pop(context, value),
            ),
          ],
        ),
      ),
    );

    if (selected != null && mounted) {
      await ref.read(settingsProvider.notifier).updateAutoBackupInterval(selected);
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
