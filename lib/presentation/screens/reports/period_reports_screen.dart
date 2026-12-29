import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/pdf/alkamly_pdf_service.dart';
import '../../../domain/entities/customer.dart';
import '../../providers/business_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/loading_skeleton.dart';
import '../customers/customer_detail_screen.dart';
import '../home/widgets/summary_card.dart';

enum _ReportPeriod { today, last7Days, last30Days, thisMonth, all }

class PeriodReportsScreen extends ConsumerStatefulWidget {
  const PeriodReportsScreen({super.key});

  @override
  ConsumerState<PeriodReportsScreen> createState() => _PeriodReportsScreenState();
}

class _PeriodReportsScreenState extends ConsumerState<PeriodReportsScreen> {
  _ReportPeriod _period = _ReportPeriod.thisMonth;
  bool _exporting = false;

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
      ref.read(businessProvider.notifier).loadBusinesses(),
    ]);
  }

  (int, int) _rangeFor(_ReportPeriod period) {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);
    switch (period) {
      case _ReportPeriod.today:
        final start = DateTime(now.year, now.month, now.day);
        return (start.millisecondsSinceEpoch ~/ 1000, end.millisecondsSinceEpoch ~/ 1000);
      case _ReportPeriod.last7Days:
        final start = end.subtract(const Duration(days: 6));
        return (
          DateTime(start.year, start.month, start.day).millisecondsSinceEpoch ~/ 1000,
          end.millisecondsSinceEpoch ~/ 1000,
        );
      case _ReportPeriod.last30Days:
        final start = end.subtract(const Duration(days: 29));
        return (
          DateTime(start.year, start.month, start.day).millisecondsSinceEpoch ~/ 1000,
          end.millisecondsSinceEpoch ~/ 1000,
        );
      case _ReportPeriod.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        return (start.millisecondsSinceEpoch ~/ 1000, end.millisecondsSinceEpoch ~/ 1000);
      case _ReportPeriod.all:
        return (0, end.millisecondsSinceEpoch ~/ 1000);
    }
  }

  String _periodLabel(_ReportPeriod p, AppStrings strings) {
    switch (p) {
      case _ReportPeriod.today:
        return strings.t('اليوم', 'Today');
      case _ReportPeriod.last7Days:
        return strings.t('آخر 7 أيام', 'Last 7 days');
      case _ReportPeriod.last30Days:
        return strings.t('آخر 30 يوم', 'Last 30 days');
      case _ReportPeriod.thisMonth:
        return strings.t('هذا الشهر', 'This month');
      case _ReportPeriod.all:
        return strings.filterAll;
    }
  }

  Future<void> _exportPdf({required bool printMode}) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final strings = ref.read(appStringsProvider);
      final (start, end) = _rangeFor(_period);
      final customers = ref.read(customerListProvider).customers;
      final txs = ref.read(transactionListProvider).transactions.where((t) {
        return t.transactionDate >= start && t.transactionDate <= end;
      }).toList();

      double totalDebt = 0;
      double totalPayments = 0;
      for (final tx in txs) {
        if (tx.isCredit) {
          totalDebt += tx.amount;
        } else {
          totalPayments += tx.amount;
        }
      }
      final debtors = customers.where((c) => c.hasOutstanding).toList()
        ..sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
      final totalReceivable =
          debtors.fold<double>(0, (sum, c) => sum + c.currentBalance);

      final file = await AlkamlyPdfService.generatePeriodReport(
        business: ref.read(businessProvider).currentBusiness,
        periodLabel: _periodLabel(_period, strings),
        startDate: start,
        endDate: end,
        totalDebt: totalDebt,
        totalPayments: totalPayments,
        totalReceivable: totalReceivable,
        topDebtors: debtors.take(15).toList(),
        transactionCount: txs.length,
      );

      if (printMode) {
        final bytes = await file.readAsBytes();
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else {
        await ShareService.sharePdf(
          file,
          subject: '${strings.navReports} - ${_periodLabel(_period, strings)}',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final customerState = ref.watch(customerListProvider);
    final txState = ref.watch(transactionListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    final (start, end) = _rangeFor(_period);
    final filteredTx = txState.transactions
        .where((t) => t.transactionDate >= start && t.transactionDate <= end)
        .toList();

    double totalDebt = 0;
    double totalPayments = 0;
    for (final tx in filteredTx) {
      if (tx.isCredit) {
        totalDebt += tx.amount;
      } else {
        totalPayments += tx.amount;
      }
    }
    final net = totalDebt - totalPayments;
    final debtors = <Customer>[...customerState.customers.where((c) => c.hasOutstanding)]
      ..sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
    final totalReceivable =
        debtors.fold<double>(0, (sum, c) => sum + c.currentBalance);

    return Scaffold(
      drawer: AppDrawer(currentRoute: Routes.reportsDashboard, onDataChanged: _loadData),
      appBar: AppBar(
        title: Text(strings.navReports),
        actions: [
          IconButton(
            tooltip: strings.t('طباعة / معاينة PDF', 'Print / Preview PDF'),
            icon: const Icon(Icons.print_outlined),
            onPressed: _exporting ? null : () => _exportPdf(printMode: true),
          ),
        ],
      ),
      body: (customerState.isLoading && customerState.customers.isEmpty)
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LoadingSkeleton(
                  width: double.infinity,
                  height: 110,
                  borderRadius: BorderRadius.circular(14),
                ),
                const SizedBox(height: 12),
                LoadingSkeleton(
                  width: double.infinity,
                  height: 180,
                  borderRadius: BorderRadius.circular(14),
                ),
              ],
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _ReportPeriod.values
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
                  Row(
                    children: [
                      Expanded(
                        child: SummaryCard(
                          title: strings.t('الديون المضافة', 'Debts Added'),
                          amount: totalDebt,
                          color: debtColor,
                          icon: Icons.arrow_upward_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SummaryCard(
                          title: strings.t('السدادات المحصلة', 'Payments Collected'),
                          amount: totalPayments,
                          color: paymentColor,
                          icon: Icons.arrow_downward_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SummaryCard(
                          title: strings.t('صافي حركة الفترة', 'Period Net'),
                          amount: net.abs(),
                          color: net > 0 ? debtColor : paymentColor,
                          icon: Icons.balance_rounded,
                          subtitle: net > 0
                              ? strings.t('زيادة في الديون', 'Net debt increase')
                              : strings.t('زيادة في التحصيل', 'Net collected'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SummaryCard(
                          title: strings.totalDueToYou,
                          amount: totalReceivable,
                          color: Theme.of(context).colorScheme.primary,
                          icon: Icons.account_balance_wallet_outlined,
                          subtitle: '${filteredTx.length} ${strings.transactionsCount}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryButton(
                    label: strings.t('مشاركة تقرير الفترة PDF', 'Share Period Report PDF'),
                    icon: Icons.picture_as_pdf_outlined,
                    fullWidth: true,
                    isLoading: _exporting,
                    onPressed: () => _exportPdf(printMode: false),
                  ),
                  const SizedBox(height: 20),
                  Text(strings.topDebtors, style: AppTextStyles.titleMedium),
                  const SizedBox(height: 8),
                  if (debtors.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(child: Text(strings.noDebtors)),
                      ),
                    )
                  else
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: debtors.take(10).length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final c = debtors[index];
                          return ListTile(
                            onTap: () {
                              Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => CustomerDetailScreen(customer: c),
                                ),
                              ).then((_) => _loadData());
                            },
                            leading: CircleAvatar(
                              backgroundColor: debtColor.withValues(alpha: 0.12),
                              child: Text('${index + 1}', style: TextStyle(color: debtColor)),
                            ),
                            title: Text(c.name, style: AppTextStyles.customerName),
                            subtitle: c.phone != null ? Text(c.phone!) : null,
                            trailing: Text(
                              CurrencyUtils.formatCurrency(c.currentBalance),
                              style: AppTextStyles.transactionAmount.copyWith(color: debtColor),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
