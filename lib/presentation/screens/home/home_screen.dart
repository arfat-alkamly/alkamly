import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../settings/settings_screen.dart';
import '../customers/add_customer_screen.dart';
import '../../../core/theme/colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../providers/customer_provider.dart';
import '../../providers/transaction_provider.dart';
import '../customers/customer_list_screen.dart';
import '../transactions/add_transaction_screen.dart';
import 'widgets/summary_card.dart';
import 'widgets/recent_transactions_widget.dart';

/// Home screen with dashboard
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
    // Load initial data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final businessId = ref.read(currentBusinessIdProvider);
    ref.read(customerListProvider.notifier).loadCustomers(businessId);
    ref.read(transactionListProvider.notifier).loadTransactions(businessId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _selectedIndex == 0 ? _buildDashboard() : const CustomerListScreen(),
      floatingActionButton: FloatingActionButton(
        tooltip: _selectedIndex == 0 ? 'تسجيل دين أو سداد' : 'إضافة عميل',
        onPressed: () {
          final destination = _selectedIndex == 0
              ? const AddTransactionScreen()
              : const AddCustomerScreen();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => destination),
          ).then((_) => _loadData());
        },
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'العملاء',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final customerState = ref.watch(customerListProvider);
    final transactionState = ref.watch(transactionListProvider);

    // Calculate summary
    double totalReceivable = 0;
    double totalPayable = 0;

    for (final customer in customerState.customers) {
      if (customer.hasOutstanding) {
        totalReceivable += customer.currentBalance;
      } else if (customer.hasCredit) {
        totalPayable += customer.currentBalance.abs();
      }
    }

    if (customerState.isLoading || transactionState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () async {
        _loadData();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: SummaryCard(
                  title: 'ديون مستحقة لك',
                  amount: totalReceivable,
                  color: AppColors.success,
                  icon: Icons.arrow_downward,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SummaryCard(
                  title: 'مبالغ عليك',
                  amount: totalPayable,
                  color: AppColors.error,
                  icon: Icons.arrow_upward,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Quick Stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ملخص الحسابات',
                    style: AppTextStyles.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'إجمالي العملاء',
                    customerState.customers.length.toString(),
                  ),
                  _buildStatRow(
                    'إجمالي العمليات',
                    transactionState.transactions.length.toString(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Recent Transactions
          Text(
            'آخر العمليات',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: 12),

          RecentTransactionsWidget(
            transactions: transactionState.transactions.take(10).toList(),
            customers: customerState.customers,
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
