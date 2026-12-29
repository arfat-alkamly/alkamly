import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../providers/business_provider.dart';

/// Main navigation drawer containing all 13 required sections for Alkamly.
class AppDrawer extends ConsumerWidget {
  final String currentRoute;
  final VoidCallback? onDataChanged;

  const AppDrawer({
    super.key,
    required this.currentRoute,
    this.onDataChanged,
  });

  void _navigate(
    BuildContext context,
    String route, {
    Object? arguments,
  }) {
    Navigator.pop(context); // Close drawer
    if (route == currentRoute && arguments == null) return;
    if (route == Routes.home) {
      Navigator.pushNamedAndRemoveUntil(context, Routes.home, (r) => false);
      return;
    }
    Navigator.pushNamed(context, route, arguments: arguments).then((_) {
      onDataChanged?.call();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final business = ref.watch(businessProvider).currentBusiness;
    final shopName = (business?.name.trim().isNotEmpty ?? false)
        ? business!.name.trim()
        : strings.appName;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              bottom: 18,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shopName,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.appTagline,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.offline_pin_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        '${strings.offlineBadge} • ${strings.currencyCode}',
                        style: AppTextStyles.labelSmall.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              children: [
                _DrawerItem(
                  icon: Icons.home_rounded,
                  label: strings.navHome,
                  selected: currentRoute == Routes.home,
                  onTap: () => _navigate(context, Routes.home),
                ),
                _DrawerItem(
                  icon: Icons.people_rounded,
                  label: strings.navCustomers,
                  selected: currentRoute == Routes.customerList,
                  onTap: () => _navigate(context, Routes.customerList),
                ),
                _DrawerItem(
                  icon: Icons.arrow_upward_rounded,
                  label: strings.navAddDebt,
                  iconColor: isDark ? AppColors.errorLight : AppColors.error,
                  onTap: () => _navigate(
                    context,
                    Routes.addTransaction,
                    arguments: {'initialType': AppConstants.transactionTypeCredit},
                  ),
                ),
                _DrawerItem(
                  icon: Icons.arrow_downward_rounded,
                  label: strings.navRecordPayment,
                  iconColor: isDark ? AppColors.successLight : AppColors.success,
                  onTap: () => _navigate(
                    context,
                    Routes.addTransaction,
                    arguments: {'initialType': AppConstants.transactionTypeDebit},
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(),
                ),
                _DrawerItem(
                  icon: Icons.receipt_long_rounded,
                  label: strings.navTransactions,
                  selected: currentRoute == Routes.transactionList,
                  onTap: () => _navigate(context, Routes.transactionList),
                ),
                _DrawerItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: strings.navStatement,
                  selected: currentRoute == Routes.ledgerReport,
                  onTap: () => _navigate(context, Routes.ledgerReport),
                ),
                _DrawerItem(
                  icon: Icons.bar_chart_rounded,
                  label: strings.navReports,
                  selected: currentRoute == Routes.reportsDashboard,
                  onTap: () => _navigate(context, Routes.reportsDashboard),
                ),
                _DrawerItem(
                  icon: Icons.description_outlined,
                  label: strings.navReceipts,
                  selected: currentRoute == Routes.invoiceList,
                  onTap: () => _navigate(context, Routes.invoiceList),
                ),
                _DrawerItem(
                  icon: Icons.notifications_active_outlined,
                  label: strings.navReminders,
                  selected: currentRoute == Routes.reminderList,
                  onTap: () => _navigate(context, Routes.reminderList),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(),
                ),
                _DrawerItem(
                  icon: Icons.backup_rounded,
                  label: strings.navBackup,
                  selected: currentRoute == Routes.backupRestore,
                  onTap: () => _navigate(context, Routes.backupRestore),
                ),
                _DrawerItem(
                  icon: Icons.settings_outlined,
                  label: strings.navSettings,
                  selected: currentRoute == Routes.settings,
                  onTap: () => _navigate(context, Routes.settings),
                ),
                _DrawerItem(
                  icon: Icons.storefront_outlined,
                  label: strings.navShopInfo,
                  selected: currentRoute == Routes.businessProfile,
                  onTap: () => _navigate(context, Routes.businessProfile),
                ),
                _DrawerItem(
                  icon: Icons.info_outline_rounded,
                  label: strings.navDeveloperInfo,
                  selected: currentRoute == Routes.about,
                  onTap: () => _navigate(context, Routes.about),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color? iconColor;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeColor = colorScheme.secondary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? activeColor.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: selected
                        ? activeColor
                        : (iconColor ?? colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? activeColor : colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
