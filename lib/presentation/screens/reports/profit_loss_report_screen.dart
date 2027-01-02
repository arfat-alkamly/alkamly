import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../providers/report_provider.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';

class ProfitLossReportScreen extends ConsumerStatefulWidget {
  const ProfitLossReportScreen({super.key});

  @override
  ConsumerState<ProfitLossReportScreen> createState() =>
      _ProfitLossReportScreenState();
}

class _ProfitLossReportScreenState
    extends ConsumerState<ProfitLossReportScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _generateReport());
  }

  Future<void> _selectDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: isStart ? _endDate : DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _generateReport() async {
    setState(() => _isGenerating = true);
    await ref.read(reportProvider.notifier).generateProfitLossReport(
      businessId: 1,
      startDate: _startDate.millisecondsSinceEpoch ~/ 1000,
      endDate: _endDate.millisecondsSinceEpoch ~/ 1000,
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

  Widget _categoryCard(String title, Map<String, double> values) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const Divider(),
            if (values.isEmpty)
              const Text('No category data for this period')
            else
              ...values.entries.map((entry) => _amountRow(entry.key, entry.value)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportProvider);
    final report = state.profitLossReport;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profit & Loss'),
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
                  const Text('Report period'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _selectDate(isStart: true),
                          child: Text(app_date.AppDateUtils.formatTimestamp(
                            _startDate.millisecondsSinceEpoch ~/ 1000,
                          )),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _selectDate(isStart: false),
                          child: Text(app_date.AppDateUtils.formatTimestamp(
                            _endDate.millisecondsSinceEpoch ~/ 1000,
                          )),
                        ),
                      ),
                    ],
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
                        height: 130,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      const SizedBox(height: 12),
                      LoadingSkeleton.rectangle(
                        width: double.infinity,
                        height: 220,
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
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    children: [
                                      Text(
                                        report.isProfitable
                                            ? 'NET PROFIT'
                                            : report.isInLoss
                                                ? 'NET LOSS'
                                                : 'BREAK EVEN',
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        CurrencyUtils.formatCurrency(report.netProfit.abs()),
                                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: report.isProfitable ? Colors.green : Colors.red,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${app_date.AppDateUtils.formatTimestamp(report.startDate)} – ${app_date.AppDateUtils.formatTimestamp(report.endDate)}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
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
                                      Text('Summary', style: Theme.of(context).textTheme.titleMedium),
                                      const Divider(),
                                      _amountRow('Total revenue', report.totalRevenue),
                                      _amountRow('Total expenses', report.totalExpenses),
                                      _amountRow('Gross profit', report.grossProfit),
                                      const Divider(),
                                      _amountRow('Net profit', report.netProfit, bold: true),
                                      _amountRow('Profit margin', report.profitMargin),
                                    ],
                                  ),
                                ),
                              ),
                              _categoryCard('Revenue by category', report.revenueByCategory),
                              _categoryCard('Expenses by category', report.expensesByCategory),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}
