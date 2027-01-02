import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/currency_utils.dart';
import '../../../domain/entities/reports.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../providers/report_provider.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';

class BalanceSheetReportScreen extends ConsumerStatefulWidget {
  const BalanceSheetReportScreen({super.key});

  @override
  ConsumerState<BalanceSheetReportScreen> createState() =>
      _BalanceSheetReportScreenState();
}

class _BalanceSheetReportScreenState
    extends ConsumerState<BalanceSheetReportScreen> {
  DateTime _asOfDate = DateTime.now();
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _generateReport());
  }

  Future<void> _selectAsOfDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _asOfDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _asOfDate = picked);
  }

  Future<void> _generateReport() async {
    setState(() => _isGenerating = true);
    await ref.read(reportProvider.notifier).generateBalanceSheetReport(
      businessId: 1,
      asOfDate: _asOfDate.millisecondsSinceEpoch ~/ 1000,
    );
    if (mounted) setState(() => _isGenerating = false);
  }

  Widget _amountRow(String label, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            CurrencyUtils.formatCurrency(amount),
            style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _customerBalances(String title, List<CustomerBalance> balances) {
    if (balances.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const Divider(),
            ...balances.map((entry) => _amountRow(entry.customerName, entry.balance)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportProvider);
    final report = state.balanceSheetReport;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Balance Sheet'),
        actions: [
          IconButton(
            onPressed: _isGenerating ? null : _generateReport,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh report',
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('As of date'),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _selectAsOfDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(app_date.AppDateUtils.formatTimestamp(
                      _asOfDate.millisecondsSinceEpoch ~/ 1000,
                    )),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isGenerating ? null : _generateReport,
                      child: Text(_isGenerating ? 'Generating…' : 'Generate report'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: state.isLoading
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      LoadingSkeleton.rectangle(
                        width: double.infinity,
                        height: 140,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      const SizedBox(height: 12),
                      LoadingSkeleton.rectangle(
                        width: double.infinity,
                        height: 240,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ],
                  )
                : state.error != null
                    ? ErrorState(message: state.error!, onRetry: _generateReport)
                    : report == null
                        ? const Center(child: Text('No report generated'))
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            children: [
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    children: [
                                      Text('Net worth', style: Theme.of(context).textTheme.titleMedium),
                                      const SizedBox(height: 8),
                                      Text(
                                        CurrencyUtils.formatCurrency(report.netWorth),
                                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: report.hasPositiveNetWorth ? Colors.green : Colors.red,
                                        ),
                                      ),
                                      const Divider(height: 24),
                                      _amountRow('Total assets', report.totalAssets, bold: true),
                                      _amountRow('Total liabilities', report.totalLiabilities, bold: true),
                                    ],
                                  ),
                                ),
                              ),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Assets', style: Theme.of(context).textTheme.titleMedium),
                                      const Divider(),
                                      _amountRow('Cash in hand', report.cashInHand),
                                      _amountRow('Accounts receivable', report.totalReceivable),
                                      _amountRow('Inventory value', report.inventoryValue),
                                      const Divider(),
                                      _amountRow('Total assets', report.totalAssets, bold: true),
                                    ],
                                  ),
                                ),
                              ),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Liabilities', style: Theme.of(context).textTheme.titleMedium),
                                      const Divider(),
                                      _amountRow('Accounts payable', report.totalPayable),
                                      const Divider(),
                                      _amountRow('Total liabilities', report.totalLiabilities, bold: true),
                                    ],
                                  ),
                                ),
                              ),
                              _customerBalances('Receivables by customer', report.receivables),
                              _customerBalances('Payables by customer', report.payables),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}
