import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../domain/entities/customer.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';
import 'add_customer_screen.dart';
import 'customer_detail_screen.dart';

enum _CustomerFilter { all, debtors, credit, settled }

enum _CustomerSort { highestDebt, lowestDebt, name, newest }

/// Full standalone route screen for Customers list.
class CustomerListScreen extends ConsumerWidget {
  const CustomerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return Scaffold(
      drawer: const AppDrawer(currentRoute: Routes.customerList),
      appBar: AppBar(title: Text(strings.navCustomers)),
      body: const CustomerListBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
          ).then((_) {
            final businessId = ref.read(currentBusinessIdProvider);
            ref.read(customerListProvider.notifier).loadCustomers(businessId);
          });
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(strings.addCustomer),
      ),
    );
  }
}

/// Reusable Customers body with instant search, filter chips, and sorting.
class CustomerListBody extends ConsumerStatefulWidget {
  const CustomerListBody({super.key});

  @override
  ConsumerState<CustomerListBody> createState() => _CustomerListBodyState();
}

class _CustomerListBodyState extends ConsumerState<CustomerListBody> {
  final _searchController = TextEditingController();
  String _query = '';
  _CustomerFilter _filter = _CustomerFilter.all;
  _CustomerSort _sort = _CustomerSort.highestDebt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(customerListProvider);
      if (state.customers.isEmpty && !state.isLoading) {
        _reload();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final businessId = ref.read(currentBusinessIdProvider);
    await ref.read(customerListProvider.notifier).loadCustomers(businessId);
  }

  List<Customer> _applyFilters(List<Customer> source) {
    final q = _query.trim().toLowerCase();
    final filtered = source.where((c) {
      final matchesQuery = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          (c.phone?.toLowerCase().contains(q) ?? false);
      if (!matchesQuery) return false;
      switch (_filter) {
        case _CustomerFilter.all:
          return true;
        case _CustomerFilter.debtors:
          return c.hasOutstanding;
        case _CustomerFilter.credit:
          return c.hasCredit;
        case _CustomerFilter.settled:
          return c.isSettled;
      }
    }).toList();

    filtered.sort((a, b) {
      switch (_sort) {
        case _CustomerSort.highestDebt:
          return b.currentBalance.compareTo(a.currentBalance);
        case _CustomerSort.lowestDebt:
          return a.currentBalance.compareTo(b.currentBalance);
        case _CustomerSort.name:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case _CustomerSort.newest:
          return b.createdAt.compareTo(a.createdAt);
      }
    });
    return filtered;
  }

  String _sortLabel(_CustomerSort sort, AppStrings strings) {
    switch (sort) {
      case _CustomerSort.highestDebt:
        return strings.sortHighestDebt;
      case _CustomerSort.lowestDebt:
        return strings.sortLowestDebt;
      case _CustomerSort.name:
        return strings.sortName;
      case _CustomerSort.newest:
        return strings.sortNewest;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final state = ref.watch(customerListProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    if (state.isLoading && state.customers.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (_, __) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LoadingSkeleton(
            width: double.infinity,
            height: 72,
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }

    if (state.error != null && state.customers.isEmpty) {
      return ErrorState(
        message: state.error!,
        onRetry: _reload,
      );
    }

    if (state.customers.isEmpty) {
      return EmptyState(
        icon: Icons.people_outline_rounded,
        title: strings.noCustomersTitle,
        subtitle: strings.noCustomersSubtitle,
        actionLabel: strings.addCustomer,
        onAction: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
          ).then((_) => _reload());
        },
      );
    }

    final customers = _applyFilters(state.customers);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: strings.searchCustomersHint,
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
              const SizedBox(width: 8),
              PopupMenuButton<_CustomerSort>(
                tooltip: _sortLabel(_sort, strings),
                initialValue: _sort,
                onSelected: (value) => setState(() => _sort = value),
                icon: const Icon(Icons.sort_rounded),
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  side: BorderSide(color: theme.colorScheme.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                itemBuilder: (context) => _CustomerSort.values
                    .map(
                      (s) => PopupMenuItem(
                        value: s,
                        child: Row(
                          children: [
                            if (_sort == s)
                              Icon(Icons.check_rounded, size: 18, color: theme.colorScheme.secondary)
                            else
                              const SizedBox(width: 18),
                            const SizedBox(width: 8),
                            Text(_sortLabel(s, strings)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _FilterChip(
                label: '${strings.filterAll} (${state.customers.length})',
                selected: _filter == _CustomerFilter.all,
                onTap: () => setState(() => _filter = _CustomerFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: '${strings.filterDebtors} (${state.customers.where((c) => c.hasOutstanding).length})',
                selected: _filter == _CustomerFilter.debtors,
                onTap: () => setState(() => _filter = _CustomerFilter.debtors),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: '${strings.filterCredit} (${state.customers.where((c) => c.hasCredit).length})',
                selected: _filter == _CustomerFilter.credit,
                onTap: () => setState(() => _filter = _CustomerFilter.credit),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: '${strings.filterSettled} (${state.customers.where((c) => c.isSettled).length})',
                selected: _filter == _CustomerFilter.settled,
                onTap: () => setState(() => _filter = _CustomerFilter.settled),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: customers.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 64),
                      Icon(
                        Icons.search_off_rounded,
                        size: 52,
                        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          strings.noSearchResults,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: customers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final customer = customers[index];
                      final color = customer.hasOutstanding
                          ? debtColor
                          : customer.hasCredit
                              ? paymentColor
                              : theme.colorScheme.onSurfaceVariant;
                      final statusText = customer.hasOutstanding
                          ? strings.statusDue
                          : customer.hasCredit
                              ? strings.statusCredit
                              : strings.statusSettled;

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CustomerDetailScreen(customer: customer),
                              ),
                            ).then((_) => _reload());
                          },
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.12),
                            child: Text(
                              customer.name.isNotEmpty ? customer.name[0] : '؟',
                              style: AppTextStyles.titleMedium.copyWith(color: color),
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
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyUtils.formatCurrency(customer.absoluteBalance),
                                style: AppTextStyles.transactionAmount.copyWith(color: color),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                statusText,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: VisualDensity.standard,
    );
  }
}
