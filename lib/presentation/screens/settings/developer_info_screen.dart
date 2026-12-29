import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../widgets/common/app_drawer.dart';

class DeveloperInfoScreen extends ConsumerStatefulWidget {
  const DeveloperInfoScreen({super.key});

  @override
  ConsumerState<DeveloperInfoScreen> createState() => _DeveloperInfoScreenState();
}

class _DeveloperInfoScreenState extends ConsumerState<DeveloperInfoScreen> {
  String _version = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = '${info.version} (${info.buildNumber})');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppDrawer(currentRoute: Routes.about),
      appBar: AppBar(title: Text(strings.navDeveloperInfo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.primary,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(strings.appName, style: AppTextStyles.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    strings.appTagline,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Chip(label: Text('${strings.t('الإصدار', 'Version')} $_version')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.storage_rounded, color: AppColors.accent),
                  title: Text(strings.t('التخزين المحلي', 'Local Storage')),
                  subtitle: Text(
                    strings.t(
                      'قاعدة بيانات SQLite محلية على الجهاز دون الاعتماد على خادم خارجي',
                      'On-device SQLite database with no external server required',
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.currency_exchange_rounded, color: AppColors.accent),
                  title: Text(strings.t('العملة المعتمدة', 'Default Currency')),
                  subtitle: Text(
                    strings.t('الريال اليمني (YER - ر.ي)', 'Yemeni Rial (YER)'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.code_rounded, color: AppColors.accent),
                  title: Text(strings.t('تطوير', 'Developer')),
                  subtitle: const Text('arfat-alkamly • Flutter Android'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock_outline_rounded, color: AppColors.success),
                  title: Text(strings.t('الخصوصية والأمان', 'Privacy')),
                  subtitle: Text(
                    strings.t(
                      'جميع بيانات العملاء والديون تبقى على جهازك ولا تُرسل تلقائياً لأي طرف',
                      'All customer and debt data stays on your device and is never sent automatically',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
