import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../../core/constants/app_constants.dart';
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
import '../../providers/transaction_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_skeleton.dart';

/// Receipts & Invoices screen backed by real debt/payment transactions in SQLite.
/// Generates RTL Arabic PDF receipts (إيصال دين / إيصال سداد) — not a POS invoice tool.
class ReceiptsScreen extends ConsumerStatefulWidget {
  const ReceiptsScreen({super.key});

  @override
  ConsumerState<ReceiptsScreen> createState() => _ReceiptsScreenState();
}

class _ReceiptsScreenState extends ConsumerState<ReceiptsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int? _busyTxId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final businessId = ref.read(currentBusinessIdProvider);
    await Future.wait([
      ref.read(transactionListProvider.notifier).loadTransactions(businessId),
      ref.read(customerListProvider.notifier).loadCustomers(businessId),
      ref.read(businessProvider.notifier).loadBusinesses(),
    ]);
  }

  Future<void> _sharePdf(Transaction tx, Customer customer) async {
    if (_busyTxId != null) return;
    setState(() => _busyTxId = tx.id);
    try {
      final file = await AlkamlyPdfService.generateTransactionReceipt(
        business: ref.read(businessProvider).currentBusiness,
        customer: customer,
        transaction: tx,
      );
      await ShareService.sharePdf(
        file,
        subject: tx.isCredit ? 'إيصال دين - ${customer.name}' : 'إيصال سداد - ${customer.name}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busyTxId = null);
    }
  }

  Future<void> _printPdf(Transaction tx, Customer customer) async {
    if (_busyTxId != null) return;
    setState(() => _busyTxId = tx.id);
    try {
      final file = await AlkamlyPdfService.generateTransactionReceipt(
        business: ref.read(businessProvider).currentBusiness,
        customer: customer,
        transaction: tx,
      );
      final bytes = await file.readAsBytes();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busyTxId = null);
    }
  }

  Future<void> _shareText(Transaction tx, Customer customer, bool useWhatsApp) async {
    final strings = ref.read(appStringsProvider);
    final business = ref.read(businessProvider).currentBusiness;
    final text = ShareService.formatTransactionMessage(
      business: business,
      customer: customer,
      transaction: tx,
      isArabic: strings.isArabic,
    );
    if (useWhatsApp) {
      final ok = await ShareService.launchWhatsApp(phone: customer.phone, message: text);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.t(
                'تعذّر فتح واتساب — تأكد من رقم الهاتف وتثبيت التطبيق',
                'Could not launch WhatsApp — check phone number',
              ),
            ),
          ),
        );
      }
    } else {
      await ShareService.shareText(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final txState = ref.watch(transactionListProvider);
    final customers = ref.watch(customerListProvider).customers;
    final customerMap = <int, Customer>{
      for (final c in customers)
        if (c.id != null) c.id!: c,
    };

    return Scaffold(
      drawer: AppDrawer(currentRoute: Routes.invoiceList, onDataChanged: _loadData),
      appBar: AppBar(
        title: Text(strings.navReceipts),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: strings.filterAll),
            Tab(text: strings.t('إيصالات دين', 'Debt Receipts')),
            Tab(text: strings.t('إيصالات سداد', 'Payment Receipts')),
          ],
        ),
      ),
      body: txState.isLoading && txState.transactions.isEmpty
          ? ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 6,
              itemBuilder: (_, __) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LoadingSkeleton(
                  width: double.infinity,
                  height: 76,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(txState.transactions, customerMap, strings),
                _buildList(
                  txState.transactions
                      .where((t) => t.transactionType == AppConstants.transactionTypeCredit)
                      .toList(),
                  customerMap,
                  strings,
                ),
                _buildList(
                  txState.transactions
                      .where((t) => t.transactionType == AppConstants.transactionTypeDebit)
                      .toList(),
                  customerMap,
                  strings,
                ),
              ],
            ),
    );
  }

  Widget _buildList(
    List<Transaction> list,
    Map<int, Customer> customerMap,
    AppStrings strings,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.description_outlined,
        iconSize: 56,
        title: strings.t('لا توجد إيصالات بعد', 'No receipts yet'),
        subtitle: strings.t(
          'ستظهر إيصالات الديون والسداد هنا فور تسجيل أي عملية',
          'Debt and payment receipts will appear here once transactions are added',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final tx = list[index];
          final customer = customerMap[tx.customerId];
          final color = tx.isCredit ? debtColor : paymentColor;
          final isBusy = _busyTxId == tx.id;

          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  tx.isCredit ? Icons.receipt_rounded : Icons.verified_outlined,
                  color: color,
                ),
              ),
              title: Text(
                '${tx.isCredit ? strings.t('إيصال دين', 'Debt Receipt') : strings.t('إيصال سداد', 'Payment Receipt')} • #${tx.id ?? ''}',
                style: AppTextStyles.titleSmall,
              ),
              subtitle: Text(
                '${customer?.name ?? strings.t('عميل', 'Customer')} • ${AppDateUtils.formatTimestamp(tx.transactionDate)}',
                style: AppTextStyles.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: isBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          CurrencyUtils.formatCurrency(tx.amount),
                          style: AppTextStyles.transactionAmount.copyWith(color: color),
                        ),
                        if (customer != null)
                          PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'pdf') _sharePdf(tx, customer);
                              if (action == 'print') _printPdf(tx, customer);
                              if (action == 'share') _shareText(tx, customer, false);
                              if (action == 'wa') _shareText(tx, customer, true);
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'pdf',
                                child: Text(strings.t('مشاركة PDF', 'Share PDF')),
                              ),
                              PopupMenuItem(
                                value: 'print',
                                child: Text(strings.t('طباعة / معاينة', 'Print / Preview')),
                              ),
                              PopupMenuItem(
                                value: 'share',
                                child: Text(strings.t('مشاركة نص', 'Share Text')),
                              ),
                              if (customer.phone?.trim().isNotEmpty ?? false)
                                PopupMenuItem(
                                  value: 'wa',
                                  child: Text(strings.t('فتح واتساب', 'Open WhatsApp')),
                                ),
                            ],
                          ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}
