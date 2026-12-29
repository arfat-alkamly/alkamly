import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../core/theme/text_styles.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/common/app_drawer.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';
  bool _notificationsEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _loadNotificationState();
  }

  Future<void> _loadNotificationState() async {
    final enabled = await LocalNotificationService.isOptedIn();
    if (!mounted) return;
    setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _toggleNotifications(bool value) async {
    final strings = ref.read(appStringsProvider);
    final ok = await LocalNotificationService.setOptIn(value);
    final current = await LocalNotificationService.isOptedIn();
    if (!mounted) return;
    setState(() => _notificationsEnabled = current);
    if (value && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.t(
              'لم يتم منح إذن الإشعارات. يمكنك تفعيله من إعدادات النظام.',
              'Notification permission was not granted.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final settings = ref.watch(settingsProvider).settings;
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppDrawer(currentRoute: Routes.settings),
      appBar: AppBar(title: Text(strings.navSettings)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _SectionHeader(title: strings.t('التفضيلات', 'Preferences')),
          ListTile(
            leading: const Icon(Icons.language_rounded),
            title: Text(strings.t('اللغة', 'Language')),
            subtitle: Text(settings.language == 'en' ? 'English' : 'العربية (RTL)'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showLanguageDialog(context, strings),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(strings.t('المظهر', 'Appearance')),
            subtitle: Text(_themeLabel(settings.theme, strings)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showThemeDialog(context, strings),
          ),
          ListTile(
            leading: const Icon(Icons.currency_exchange_rounded),
            title: Text(strings.t('العملة', 'Currency')),
            subtitle: Text(strings.t('YER - الريال اليمني', 'YER - Yemeni Rial')),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(strings.t('التنبيهات المحلية (اختياري)', 'Local Alerts (Opt-in)')),
            subtitle: Text(
              strings.t(
                'تنبيهات لك فقط — دون إرسال رسائل تلقائية للعملاء',
                'Alerts for you only — never auto-messages customers',
              ),
            ),
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
          ),
          const Divider(height: 24),
          _SectionHeader(title: strings.t('النسخ الاحتياطي والبيانات', 'Backup & Data')),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(strings.navBackup),
            subtitle: Text(strings.t('إنشاء أو استعادة أو تصدير نسخة محلية', 'Create, restore, or export a local backup')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.pushNamed(context, Routes.backupRestore),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.schedule_rounded),
            title: Text(strings.t('نسخ احتياطي تلقائي محلي', 'Automatic local backup')),
            subtitle: Text(
              settings.autoBackupEnabled
                  ? strings.t(
                      'كل ${settings.autoBackupIntervalDays} أيام عند فتح التطبيق',
                      'Every ${settings.autoBackupIntervalDays} days on app launch',
                    )
                  : strings.t('متوقف', 'Off'),
            ),
            value: settings.autoBackupEnabled,
            onChanged: (value) =>
                ref.read(settingsProvider.notifier).toggleAutoBackup(value),
          ),
          if (settings.autoBackupEnabled)
            ListTile(
              leading: const Icon(Icons.repeat_rounded),
              title: Text(strings.t('تكرار النسخ التلقائي', 'Backup interval')),
              subtitle: Text(strings.t(
                'كل ${settings.autoBackupIntervalDays} أيام',
                'Every ${settings.autoBackupIntervalDays} days',
              )),
              onTap: () => _showBackupIntervalDialog(context, strings),
            ),
          const Divider(height: 24),
          _SectionHeader(title: strings.t('المعلومات', 'About')),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(strings.navShopInfo),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.pushNamed(context, Routes.businessProfile),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: Text(strings.navDeveloperInfo),
            subtitle: Text(_appVersion.isEmpty ? strings.offlineBadge : '${strings.t('الإصدار', 'Version')} $_appVersion'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.pushNamed(context, Routes.about),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${strings.appName} • ${strings.offlineBadge}',
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _themeLabel(String theme, AppStrings strings) {
    switch (theme) {
      case 'light':
        return strings.t('فاتح', 'Light');
      case 'dark':
        return strings.t('داكن', 'Dark');
      default:
        return strings.t('حسب الجهاز', 'System default');
    }
  }

  Future<void> _showLanguageDialog(BuildContext context, AppStrings strings) async {
    final current = ref.read(settingsProvider).settings.language;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('اختر اللغة', 'Select Language')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('العربية (RTL)'),
              trailing: current == 'ar' ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, 'ar'),
            ),
            ListTile(
              title: const Text('English (LTR)'),
              trailing: current == 'en' ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, 'en'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      await ref.read(settingsProvider.notifier).updateLanguage(selected);
    }
  }

  Future<void> _showThemeDialog(BuildContext context, AppStrings strings) async {
    final current = ref.read(settingsProvider).settings.theme;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('اختر المظهر', 'Select Theme')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(strings.t('فاتح', 'Light')),
              trailing: current == 'light' ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, 'light'),
            ),
            ListTile(
              title: Text(strings.t('داكن', 'Dark')),
              trailing: current == 'dark' ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, 'dark'),
            ),
            ListTile(
              title: Text(strings.t('حسب الجهاز', 'System default')),
              trailing: current == 'system' ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, 'system'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      await ref.read(settingsProvider.notifier).updateTheme(selected);
    }
  }

  Future<void> _showBackupIntervalDialog(BuildContext context, AppStrings strings) async {
    final current = ref.read(settingsProvider).settings.autoBackupIntervalDays;
    final options = [1, 3, 7, 14, 30];
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('تكرار النسخ التلقائي', 'Backup Interval')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (days) => ListTile(
                  title: Text(strings.t('كل $days أيام', 'Every $days days')),
                  trailing: current == days ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.pop(context, days),
                ),
              )
              .toList(),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: AppTextStyles.labelLarge.copyWith(
          color: Theme.of(context).colorScheme.secondary,
        ),
      ),
    );
  }
}
