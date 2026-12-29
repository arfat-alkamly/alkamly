import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/customer.dart';
import '../../../domain/entities/reminder.dart';
import '../../providers/business_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/reminder_list_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';
import '../customers/add_customer_screen.dart';
import '../customers/customer_detail_screen.dart';
import '../customers/customer_list_screen.dart';
import '../transactions/add_transaction_screen.dart';
import 'widgets/recent_transactions_widget.dart';
import 'widgets/summary_card.dart';

/// Home screen with Drawer navigation, concise Dashboard, and Customers tab.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final businessId = ref.read(currentBusinessIdProvider);
    await Future.wait([
      ref.read(customerListProvider.notifier).loadCustomers(businessId),
      ref.read(transactionListProvider.notifier).loadTransactions(businessId),
      ref.read(reminderListProvider.notifier).loadReminders(businessId),
      ref.read(businessProvider.notifier).loadBusinesses(),
    ]);
  }

  void _openAddTransaction(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTransactionScreen(initialType: type)),
    ).then((_) => _loadData());
  }

  void _openAddCustomer() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
    ).then((_) => _loadData());
  }

  void _openCustomer(Customer customer) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: customer)),
    ).then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final business = ref.watch(businessProvider).currentBusiness;
    final title = (business?.name.trim().isNotEmpty ?? false)
        ? business!.name.trim()
        : strings.appName;

    return Scaffold(
      drawer: AppDrawer(
        currentRoute: Routes.home,
        onDataChanged: _loadData,
      ),
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? title : strings.navCustomers),
        actions: [
          IconButton(
            tooltip: strings.navReminders,
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.pushNamed(context, Routes.reminderList)
                  .then((_) => _loadData());
            },
          ),
          IconButton(
            tooltip: strings.navSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.pushNamed(context, Routes.settings)
                  .then((_) => _loadData());
            },
          ),
        ],
      ),
      body: _selectedIndex == 0
          ? _buildDashboard(strings)
          : const CustomerListBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _selectedIndex == 0
            ? () => _openAddTransaction(AppConstants.transactionTypeCredit)
            : _openAddCustomer,
        icon: Icon(_selectedIndex == 0 ? Icons.add_rounded : Icons.person_add_alt_1_rounded),
        label: Text(_selectedIndex == 0 ? strings.navAddDebt : strings.addCustomer),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home_rounded),
            label: strings.navHome,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.people_outline_rounded),
            activeIcon: const Icon(Icons.people_rounded),
            label: strings.navCustomers,
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(AppStrings strings) {
    final customerState = ref.watch(customerListProvider);
    final transactionState = ref.watch(transactionListProvider);
    final reminderState = ref.watch(reminderListProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    final isInitialLoading =
        (customerState.isLoading && customerState.customers.isEmpty) ||
            (transactionState.isLoading && transactionState.transactions.isEmpty);

    if (isInitialLoading) {
      return _buildSkeleton();
    }

    if (customerState.error != null && customerState.customers.isEmpty) {
      return ErrorState(
        message: customerState.error!,
        onRetry: _loadData,
      );
    }

    double totalDue = 0;
    double totalCustomerCredit = 0;
    final debtors = <Customer>[];

    for (final customer in customerState.customers) {
      if (customer.hasOutstanding) {
        totalDue += customer.currentBalance;
        debtors.add(customer);
      } else if (customer.hasCredit) {
        totalCustomerCredit += customer.currentBalance.abs();
      }
    }
    debtors.sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
    final topDebtors = debtors.take(5).toList();
    final netBalance = totalDue - totalCustomerCredit;
    final overdue = reminderState.overdueReminders;
    final customerMap = <int, Customer>{
      for (final c in customerState.customers)
        if (c.id != null) c.id!: c,
    };

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          // Totals Row (Red = debt/due, Green = credit/payments)
          Row(
            children: [
              Expanded(
                child: SummaryCard(
                  title: strings.totalDueToYou,
                  amount: totalDue,
                  color: debtColor,
                  icon: Icons.arrow_upward_rounded,
                  subtitle: '${debtors.length} ${strings.debtorsCount}',
                  onTap: () => setState(() => _selectedIndex = 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryCard(
                  title: strings.totalCreditBalance,
                  amount: totalCustomerCredit,
                  color: paymentColor,
                  icon: Icons.arrow_downward_rounded,
                  subtitle: '${strings.netBalance}: ${CurrencyUtils.formatCompact(netBalance)}',
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Compact Counts Strip
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Row(
                children: [
                  _CountTile(
                    label: strings.customersCount,
                    value: customerState.customers.length.toString(),
                    icon: Icons.people_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  _CountTile(
                    label: strings.debtorsCount,
                    value: debtors.length.toString(),
                    icon: Icons.person_outline_rounded,
                    color: debtColor,
                  ),
                  _CountTile(
                    label: strings.transactionsCount,
                    value: transactionState.transactions.length.toString(),
                    icon: Icons.receipt_long_outlined,
                    color: AppColors.accent,
                  ),
                  _CountTile(
                    label: strings.overdueCount,
                    value: overdue.length.toString(),
                    icon: Icons.notifications_active_outlined,
                    color: overdue.isNotEmpty ? debtColor : paymentColor,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Quick Actions
          Text(strings.quickActions, style: AppTextStyles.titleMedium),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.arrow_upward_rounded,
                  label: strings.navAddDebt,
                  color: debtColor,
                  onTap: () => _openAddTransaction(AppConstants.transactionTypeCredit),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.arrow_downward_rounded,
                  label: strings.navRecordPayment,
                  color: paymentColor,
                  onTap: () => _openAddTransaction(AppConstants.transactionTypeDebit),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.person_add_alt_1_rounded,
                  label: strings.addCustomer,
                  color: theme.colorScheme.primary,
                  onTap: _openAddCustomer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.backup_outlined,
                  label: strings.t('نسخ احتياطي', 'Backup'),
                  color: AppColors.accent,
                  onTap: () => Navigator.pushNamed(context, Routes.backupRestore)
                      .then((_) => _loadData()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Top Debtors
          _SectionHeaderRow(
            title: strings.topDebtors,
            actionLabel: strings.viewAll,
            onAction: () => setState(() => _selectedIndex = 1),
          ),
          const SizedBox(height: 8),
          if (topDebtors.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: Text(
                    strings.noDebtors,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: topDebtors.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final customer = topDebtors[index];
                  return ListTile(
                    onTap: () => _openCustomer(customer),
                    leading: CircleAvatar(
                      backgroundColor: debtColor.withValues(alpha: 0.12),
                      child: Text(
                        customer.name.isNotEmpty ? customer.name[0] : '؟',
                        style: AppTextStyles.titleSmall.copyWith(color: debtColor),
                      ),
                    ),
                    title: Text(
                      customer.name,
                      style: AppTextStyles.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: customer.phone != null && customer.phone!.isNotEmpty
                        ? Text(
                            customer.phone!,
                            style: AppTextStyles.customerPhone.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : null,
                    trailing: Text(
                      CurrencyUtils.formatCurrency(customer.currentBalance),
                      style: AppTextStyles.transactionAmount.copyWith(color: debtColor),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 20),

          // Overdue Reminders
          _SectionHeaderRow(
            title: strings.overdueReminders,
            actionLabel: strings.viewAll,
            onAction: () => Navigator.pushNamed(context, Routes.reminderList)
                .then((_) => _loadData()),
          ),
          const SizedBox(height: 8),
          _buildOverdueCard(overdue, customerMap, strings, debtColor),

          const SizedBox(height: 20),

          // Recent Transactions
          _SectionHeaderRow(
            title: strings.recentTransactions,
            actionLabel: strings.viewAll,
            onAction: () => Navigator.pushNamed(context, Routes.transactionList)
                .then((_) => _loadData()),
          ),
          const SizedBox(height: 8),
          RecentTransactionsWidget(
            transactions: transactionState.transactions.take(8).toList(),
            customers: customerState.customers,
            onTapTransaction: (tx, customer) {
              if (customer != null) {
                _openCustomer(customer);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOverdueCard(
    List<Reminder> overdue,
    Map<int, Customer> customerMap,
    AppStrings strings,
    Color debtColor,
  ) {
    final theme = Theme.of(context);
    if (overdue.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.noOverdue,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final preview = overdue.take(3).toList();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: preview.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final reminder = preview[index];
          final customer = customerMap[reminder.customerId];
          return ListTile(
            onTap: () => Navigator.pushNamed(context, Routes.reminderList)
                .then((_) => _loadData()),
            leading: CircleAvatar(
              backgroundColor: debtColor.withValues(alpha: 0.12),
              child: Icon(Icons.alarm_rounded, color: debtColor, size: 20),
            ),
            title: Text(
              customer?.name ?? reminder.title,
              style: AppTextStyles.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              AppDateUtils.formatTimestamp(reminder.reminderDate),
              style: AppTextStyles.bodySmall.copyWith(color: debtColor),
            ),
            trailing: Text(
              CurrencyUtils.formatCurrency(reminder.amount),
              style: AppTextStyles.transactionAmount.copyWith(color: debtColor),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: LoadingSkeleton(
                width: double.infinity,
                height: 108,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LoadingSkeleton(
                width: double.infinity,
                height: 108,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        LoadingSkeleton(
          width: double.infinity,
          height: 76,
          borderRadius: BorderRadius.circular(14),
        ),
        const SizedBox(height: 18),
        LoadingSkeleton(
          width: double.infinity,
          height: 82,
          borderRadius: BorderRadius.circular(14),
        ),
        const SizedBox(height: 18),
        LoadingSkeleton(
          width: double.infinity,
          height: 220,
          borderRadius: BorderRadius.circular(14),
        ),
      ],
    );
  }
}

class _CountTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _CountTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 74),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeaderRow extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeaderRow({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTextStyles.titleMedium),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 40),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}
