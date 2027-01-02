import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/currency_utils.dart';
import '../../../domain/entities/transaction.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../providers/report_provider.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';

class DaybookReportScreen extends ConsumerStatefulWidget {
  const DaybookReportScreen({super.key});

  @override
  ConsumerState<DaybookReportScreen> createState() => _DaybookReportScreenState();
}

class _DaybookReportScreenState extends ConsumerState<DaybookReportScreen> {
  DateTime _reportDate = DateTime.now();
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _generateReport());
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _reportDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _reportDate = picked);
  }

  Future<void> _generateReport() async {
    setState(() => _isGenerating = true);
    final timestamp = _reportDate.millisecondsSinceEpoch ~/ 1000;
    await ref.read(reportProvider.notifier).generateDaybookReport(
      businessId: 1,
      startDate: timestamp,
      endDate: timestamp,
    );
    if (mounted) setState(() => _isGenerating = false);
  }

  Widget _summaryTile(String title, double value, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text(title, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(
                CurrencyUtils.formatCurrency(value),
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _transactionTile(Transaction transaction) {
    final isCredit = transaction.isCredit;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(isCredit ? Icons.arrow_upward : Icons.arrow_downward),
        ),
        title: Text(transaction.description?.trim().isNotEmpty == true
            ? transaction.description!
            : 'Customer #${transaction.customerId}'),
        subtitle: Text(
          '${app_date.AppDateUtils.formatTimestamp(transaction.transactionDate)} • ${transaction.transactionTypeDisplay}',
        ),
        trailing: Text(
          CurrencyUtils.formatCurrency(transaction.amount),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isCredit ? Colors.red : Colors.green,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reportProvider);
    final report = state.daybookReport;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daybook'),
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
                  const Text('Report date'),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _selectDate,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(app_date.AppDateUtils.formatTimestamp(
                        _reportDate.millisecondsSinceEpoch ~/ 1000,
                      )),
                    ),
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
                        height: 120,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      const SizedBox(height: 12),
                      LoadingSkeleton.rectangle(
                        width: double.infinity,
                        height: 300,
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
                              Row(
                                children: [
                                  _summaryTile('Credit', report.totalCredit, Colors.red),
                                  _summaryTile('Debit', report.totalDebit, Colors.green),
                                ],
                              ),
                              Card(
                                child: ListTile(
                                  title: const Text('Net cash flow'),
                                  trailing: Text(
                                    CurrencyUtils.formatCurrency(report.netCashFlow),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text('${report.transactionCount} transactions'),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text('Transactions', style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              if (report.transactions.isEmpty)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text('No transactions for this date'),
                                  ),
                                )
                              else
                                ...report.transactions.map(_transactionTile),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}
