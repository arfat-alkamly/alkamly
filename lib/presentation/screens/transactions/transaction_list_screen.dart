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
import '../../../domain/entities/transaction.dart';
import '../../providers/customer_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';
import 'add_transaction_screen.dart';

class TransactionListScreen extends ConsumerStatefulWidget {
  final int? customerId;

  const TransactionListScreen({super.key, this.customerId});

  @override
  ConsumerState<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends ConsumerState<TransactionListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final businessId = ref.read(currentBusinessIdProvider);
    await Future.wait([
      ref.read(transactionListProvider.notifier).loadTransactions(businessId),
      ref.read(customerListProvider.notifier).loadCustomers(businessId),
    ]);
  }

  List<Transaction> _filterList(
    List<Transaction> list,
    Map<int, Customer> customerMap, {
    String? type,
  }) {
    final q = _query.trim().toLowerCase();
    return list.where((tx) {
      if (widget.customerId != null && tx.customerId != widget.customerId) {
        return false;
      }
      if (type != null && tx.transactionType != type) return false;
      if (q.isEmpty) return true;
      final customerName = customerMap[tx.customerId]?.name.toLowerCase() ?? '';
      final desc = tx.description?.toLowerCase() ?? '';
      return customerName.contains(q) || desc.contains(q) || tx.amount.toString().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final txState = ref.watch(transactionListProvider);
    final customerState = ref.watch(customerListProvider);
    final customerMap = <int, Customer>{
      for (final c in customerState.customers)
        if (c.id != null) c.id!: c,
    };

    return Scaffold(
      drawer: widget.customerId == null
          ? AppDrawer(currentRoute: Routes.transactionList, onDataChanged: _loadData)
          : null,
      appBar: AppBar(
        title: Text(strings.navTransactions),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: strings.filterAll),
            Tab(text: strings.debtLabel),
            Tab(text: strings.paymentLabel),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: strings.t('ابحث بالعميل أو البيان أو المبلغ...', 'Search customer, note, or amount...'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: strings.t('مسح', 'Clear'),
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: txState.isLoading && txState.transactions.isEmpty
                ? ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 6,
                    itemBuilder: (_, __) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LoadingSkeleton(
                        width: double.infinity,
                        height: 68,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                : txState.error != null && txState.transactions.isEmpty
                    ? ErrorState(message: txState.error!, onRetry: _loadData)
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildList(_filterList(txState.transactions, customerMap), customerMap, strings),
                          _buildList(
                            _filterList(txState.transactions, customerMap, type: AppConstants.transactionTypeCredit),
                            customerMap,
                            strings,
                          ),
                          _buildList(
                            _filterList(txState.transactions, customerMap, type: AppConstants.transactionTypeDebit),
                            customerMap,
                            strings,
                          ),
                        ],
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
          ).then((_) => _loadData());
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.t('عملية جديدة', 'New Entry')),
      ),
    );
  }

  Widget _buildList(
    List<Transaction> items,
    Map<int, Customer> customerMap,
    AppStrings strings,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        iconSize: 56,
        title: strings.noTransactions,
        subtitle: strings.t(
          'لا توجد عمليات مطابقة للعرض حالياً',
          'No matching transactions to show',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final tx = items[index];
          final customer = customerMap[tx.customerId];
          final color = tx.isCredit ? debtColor : paymentColor;
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  tx.isCredit ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                  color: color,
                ),
              ),
              title: Text(
                customer?.name ?? strings.t('عميل غير معروف', 'Unknown customer'),
                style: AppTextStyles.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${tx.isCredit ? strings.debtLabel : strings.paymentLabel} • '
                '${AppDateUtils.formatTimestamp(tx.transactionDate)}'
                '${(tx.description?.trim().isNotEmpty ?? false) ? ' • ${tx.description!.trim()}' : ''}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                CurrencyUtils.formatCurrency(tx.amount),
                style: AppTextStyles.transactionAmount.copyWith(color: color),
              ),
            ),
          );
        },
      ),
    );
  }
}
