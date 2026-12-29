import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../providers/customer_provider.dart';
import '../../providers/transaction_provider.dart';
import '../customers/customer_list_screen.dart';
import '../transactions/add_transaction_screen.dart';
import 'widgets/summary_card.dart';
import 'widgets/recent_transactions_widget.dart';

/// Main ledger dashboard for تموينات الكاملي.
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

  void _loadData() {
    final businessId = ref.read(currentBusinessIdProvider);
    ref.read(customerListProvider.notifier).loadCustomers(businessId);
    ref.read(transactionListProvider.notifier).loadTransactions(businessId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تموينات الكاملي'),
        actions: [
          IconButton(
            tooltip: 'بحث',
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          IconButton(
            tooltip: 'المزيد',
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: _selectedIndex == 0 ? _buildDashboard() : const CustomerListScreen(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
          ).then((_) => _loadData());
        },
        icon: const Icon(Icons.add),
        label: const Text('تسجيل حركة'),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'العملاء',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    final customerState = ref.watch(customerListProvider);
    final transactionState = ref.watch(transactionListProvider);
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
      onRefresh: () async => _loadData(),
      child: ListView(
        padding: const EdgeInsets.all(AppConstants.defaultPadding),
        children: [
          Text('ملخص الحسابات', style: AppTextStyles.titleLarge),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SummaryCard(
                  title: 'مستحقات عند العملاء',
                  amount: totalReceivable,
                  color: AppColors.success,
                  icon: Icons.south_west,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SummaryCard(
                  title: 'مبالغ علينا',
                  amount: totalPayable,
                  color: AppColors.error,
                  icon: Icons.north_east,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('إحصائيات سريعة', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  _buildStatRow(
                    'عدد العملاء',
                    customerState.customers.length.toString(),
                  ),
                  _buildStatRow(
                    'عدد الحركات',
                    transactionState.transactions.length.toString(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('آخر الحركات', style: AppTextStyles.titleMedium),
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
            style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
