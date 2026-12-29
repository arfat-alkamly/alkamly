import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../../core/di/injection.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/pdf/alkamly_pdf_service.dart';
import '../../../domain/entities/customer.dart';
import '../../../domain/entities/transaction.dart';
import '../../providers/business_provider.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_skeleton.dart';

enum _StatementPeriod { all, last7Days, last30Days, thisMonth }

class AccountStatementScreen extends ConsumerStatefulWidget {
  final Customer? initialCustomer;

  const AccountStatementScreen({super.key, this.initialCustomer});

  @override
  ConsumerState<AccountStatementScreen> createState() => _AccountStatementScreenState();
}

class _AccountStatementScreenState extends ConsumerState<AccountStatementScreen> {
  Customer? _selectedCustomer;
  List<Transaction> _transactions = const [];
  _StatementPeriod _period = _StatementPeriod.all;
  bool _loading = false;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomer = widget.initialCustomer;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final businessId = ref.read(currentBusinessIdProvider);
      await ref.read(customerListProvider.notifier).loadCustomers(businessId);
      await ref.read(businessProvider.notifier).loadBusinesses();
      if (!mounted) return;
      if (_selectedCustomer == null) {
        final customers = ref.read(customerListProvider).customers;
        if (customers.isNotEmpty) {
          _selectedCustomer = customers.first;
        }
      }
      await _loadTransactions();
    });
  }

  Future<void> _loadTransactions() async {
    final customerId = _selectedCustomer?.id;
    if (customerId == null) {
      setState(() => _transactions = const []);
      return;
    }
    setState(() => _loading = true);
    final result = await ref.read(getTransactionsByCustomerUseCaseProvider)(
      customerId: customerId,
    );
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
      },
      (list) => setState(() {
        _transactions = list;
        _loading = false;
      }),
    );
  }

  (int?, int?) _dateRange() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    switch (_period) {
      case _StatementPeriod.all:
        return (null, null);
      case _StatementPeriod.last7Days:
        final start = end.subtract(const Duration(days: 6));
        return (
          DateTime(start.year, start.month, start.day).millisecondsSinceEpoch ~/ 1000,
          end.millisecondsSinceEpoch ~/ 1000,
        );
      case _StatementPeriod.last30Days:
        final start = end.subtract(const Duration(days: 29));
        return (
          DateTime(start.year, start.month, start.day).millisecondsSinceEpoch ~/ 1000,
          end.millisecondsSinceEpoch ~/ 1000,
        );
      case _StatementPeriod.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        return (start.millisecondsSinceEpoch ~/ 1000, end.millisecondsSinceEpoch ~/ 1000);
    }
  }

  List<Transaction> _filteredTransactions() {
    final (start, end) = _dateRange();
    final list = _transactions.where((tx) {
      if (start != null && tx.transactionDate < start) return false;
      if (end != null && tx.transactionDate > end) return false;
      return true;
    }).toList();
    list.sort((a, b) => a.transactionDate.compareTo(b.transactionDate));
    return list;
  }

  Future<void> _sharePdf() async {
    if (_exporting || _selectedCustomer == null) return;
    setState(() => _exporting = true);
    try {
      final (start, end) = _dateRange();
      final business = ref.read(businessProvider).currentBusiness;
      final file = await AlkamlyPdfService.generateCustomerStatement(
        business: business,
        customer: _selectedCustomer!,
        transactions: _filteredTransactions(),
        startDate: start,
        endDate: end,
      );
      await ShareService.sharePdf(
        file,
        subject: 'كشف حساب - ${_selectedCustomer!.name}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _printPdf() async {
    if (_exporting || _selectedCustomer == null) return;
    setState(() => _exporting = true);
    try {
      final (start, end) = _dateRange();
      final business = ref.read(businessProvider).currentBusiness;
      final file = await AlkamlyPdfService.generateCustomerStatement(
        business: business,
        customer: _selectedCustomer!,
        transactions: _filteredTransactions(),
        startDate: start,
        endDate: end,
      );
      final bytes = await file.readAsBytes();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _sendWhatsApp() async {
    if (_selectedCustomer == null) return;
    final strings = ref.read(appStringsProvider);
    final business = ref.read(businessProvider).currentBusiness;
    final msg = ShareService.formatBalanceMessage(
      business: business,
      customer: _selectedCustomer!,
      isArabic: strings.isArabic,
    );
    final ok = await ShareService.launchWhatsApp(
      phone: _selectedCustomer!.phone,
      message: msg,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.t(
              'تعذّر فتح واتساب — تأكد من رقم الهاتف وتثبيت التطبيق',
              'Could not launch WhatsApp — check phone number and app installation',
            ),
          ),
        ),
      );
    }
  }

  String _periodLabel(_StatementPeriod p, AppStrings strings) {
    switch (p) {
      case _StatementPeriod.all:
        return strings.filterAll;
      case _StatementPeriod.last7Days:
        return strings.t('آخر 7 أيام', 'Last 7 days');
      case _StatementPeriod.last30Days:
        return strings.t('آخر 30 يوم', 'Last 30 days');
      case _StatementPeriod.thisMonth:
        return strings.t('هذا الشهر', 'This month');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final customers = ref.watch(customerListProvider).customers;
    final filtered = _filteredTransactions();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    double totalDebt = 0;
    double totalPayment = 0;
    for (final tx in filtered) {
      if (tx.isCredit) {
        totalDebt += tx.amount;
      } else {
        totalPayment += tx.amount;
      }
    }

    return Scaffold(
      drawer: widget.initialCustomer == null
          ? const AppDrawer(currentRoute: Routes.ledgerReport)
          : null,
      appBar: AppBar(
        title: Text(strings.navStatement),
        actions: [
          IconButton(
            tooltip: strings.t('طباعة / معاينة PDF', 'Print / Preview PDF'),
            icon: const Icon(Icons.print_outlined),
            onPressed: _selectedCustomer == null || _exporting ? null : _printPdf,
          ),
        ],
      ),
      body: customers.isEmpty
          ? EmptyState(
              icon: Icons.people_outline_rounded,
              title: strings.noCustomersTitle,
              subtitle: strings.noCustomersSubtitle,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<Customer>(
                  initialValue: customers.any((c) => c.id == _selectedCustomer?.id)
                      ? customers.firstWhere((c) => c.id == _selectedCustomer?.id)
                      : null,
                  decoration: InputDecoration(
                    labelText: strings.selectCustomerLabel,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  items: customers
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (c) {
                    setState(() => _selectedCustomer = c);
                    _loadTransactions();
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _StatementPeriod.values
                      .map(
                        (p) => ChoiceChip(
                          label: Text(_periodLabel(p, strings)),
                          selected: _period == p,
                          onSelected: (_) => setState(() => _period = p),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MiniStat(
                            label: strings.debtLabel,
                            value: CurrencyUtils.formatCurrency(totalDebt),
                            color: debtColor,
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: strings.paymentLabel,
                            value: CurrencyUtils.formatCurrency(totalPayment),
                            color: paymentColor,
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: strings.t('الرصيد', 'Balance'),
                            value: CurrencyUtils.formatCurrency(
                              _selectedCustomer?.absoluteBalance ?? 0,
                            ),
                            color: (_selectedCustomer?.hasOutstanding ?? false)
                                ? debtColor
                                : paymentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppPrimaryButton(
                        label: strings.t('مشاركة PDF', 'Share PDF'),
                        icon: Icons.picture_as_pdf_outlined,
                        isLoading: _exporting,
                        onPressed: _selectedCustomer == null ? null : _sharePdf,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppSecondaryButton(
                        label: strings.whatsapp,
                        icon: Icons.chat_outlined,
                        foregroundColor: AppColors.success,
                        onPressed: _selectedCustomer?.phone == null ? null : _sendWhatsApp,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_loading)
                  LoadingSkeleton(
                    width: double.infinity,
                    height: 180,
                    borderRadius: BorderRadius.circular(14),
                  )
                else if (filtered.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(child: Text(strings.noTransactions)),
                    ),
                  )
                else
                  _buildRunningTable(filtered, strings, debtColor, paymentColor),
              ],
            ),
    );
  }

  Widget _buildRunningTable(
    List<Transaction> list,
    AppStrings strings,
    Color debtColor,
    Color paymentColor,
  ) {
    final customer = _selectedCustomer!;
    double running = customer.openingBalanceType == 'CREDIT'
        ? customer.openingBalance
        : -customer.openingBalance;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: list.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final tx = list[index];
          running += tx.isCredit ? tx.amount : -tx.amount;
          final color = tx.isCredit ? debtColor : paymentColor;
          return ListTile(
            title: Text(
              (tx.description?.trim().isNotEmpty ?? false)
                  ? tx.description!.trim()
                  : (tx.isCredit ? strings.debtLabel : strings.paymentLabel),
              style: AppTextStyles.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              AppDateUtils.formatTimestamp(tx.transactionDate),
              style: AppTextStyles.bodySmall,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${tx.isCredit ? '+' : '-'}${CurrencyUtils.formatCurrency(tx.amount)}',
                  style: AppTextStyles.transactionAmount.copyWith(color: color),
                ),
                Text(
                  '${strings.t('الرصيد:', 'Bal:')} ${CurrencyUtils.formatCurrency(running)}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppTextStyles.titleSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
