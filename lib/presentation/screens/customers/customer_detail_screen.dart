import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/pdf/alkamly_pdf_service.dart';
import '../../../domain/entities/customer.dart';
import '../../../domain/entities/transaction.dart';
import '../../providers/business_provider.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_skeleton.dart';
import '../statements/account_statement_screen.dart';
import '../transactions/add_transaction_screen.dart';
import 'add_customer_screen.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  final Customer customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  ConsumerState<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> {
  late Customer _customer;
  List<Transaction> _transactions = [];
  bool _isLoading = true;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);

    final customerId = _customer.id;
    if (customerId == null) {
      setState(() => _isLoading = false);
      return;
    }

    final getCustomer = ref.read(getCustomerByIdUseCaseProvider);
    final getTransactions = ref.read(getTransactionsByCustomerUseCaseProvider);

    final customerResult = await getCustomer(customerId);
    final txResult = await getTransactions(customerId: customerId);

    if (!mounted) return;
    customerResult.fold((_) {}, (fresh) => _customer = fresh);
    txResult.fold(
      (failure) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
      },
      (transactions) {
        setState(() {
          _transactions = transactions;
          _isLoading = false;
        });
      },
    );
  }

  Future<void> _launchUri(Uri uri, String fallbackError) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fallbackError)),
      );
    }
  }

  Future<void> _makePhoneCall() async {
    final phone = _customer.phone?.trim();
    if (phone == null || phone.isEmpty) return;
    final strings = ref.read(appStringsProvider);
    await _launchUri(
      Uri(scheme: 'tel', path: phone),
      strings.t('تعذّر إجراء المكالمة', 'Could not place call'),
    );
  }

  Future<void> _sendSMS() async {
    final phone = _customer.phone?.trim();
    if (phone == null || phone.isEmpty) return;
    final strings = ref.read(appStringsProvider);
    await _launchUri(
      Uri(scheme: 'sms', path: phone),
      strings.t('تعذّر فتح الرسائل', 'Could not open SMS'),
    );
  }

  Future<void> _editCustomer() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddCustomerScreen(customer: _customer)),
    );
    await _refresh();
  }

  Future<void> _deleteCustomer() async {
    if (_isDeleting || _customer.id == null) return;
    final strings = ref.read(appStringsProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('حذف العميل', 'Delete Customer')),
        content: Text(
          strings.t(
            'هل تريد حذف العميل "${_customer.name}"؟ سيتم حذف جميع عملياته المرتبطة.',
            'Delete "${_customer.name}"? All linked transactions will also be removed.',
          ),
        ),
        actions: [
          AppTextButton(
            label: strings.cancel,
            onPressed: () => Navigator.pop(context, false),
          ),
          AppDestructiveButton(
            label: strings.delete,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    final result = await ref.read(deleteCustomerUseCaseProvider)(_customer.id!);
    if (!mounted) return;
    setState(() => _isDeleting = false);

    result.fold(
      (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.t('تعذّر حذف العميل', 'Could not delete customer'))),
      ),
      (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('تم حذف العميل', 'Customer deleted'))),
        );
        Navigator.pop(context);
      },
    );
  }

  void _openAddTransaction(String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(customer: _customer, initialType: type),
      ),
    ).then((_) => _refresh());
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    final balanceColor = _customer.hasOutstanding
        ? debtColor
        : _customer.hasCredit
            ? paymentColor
            : theme.colorScheme.onSurfaceVariant;
    final statusText = _customer.hasOutstanding
        ? strings.statusDue
        : _customer.hasCredit
            ? strings.statusCredit
            : strings.statusSettled;

    return Scaffold(
      appBar: AppBar(
        title: Text(_customer.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: strings.editCustomer,
            onPressed: _editCustomer,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'call') _makePhoneCall();
              if (value == 'sms') _sendSMS();
              if (value == 'delete') _deleteCustomer();
            },
            itemBuilder: (context) => [
              if (_customer.phone != null && _customer.phone!.isNotEmpty) ...[
                PopupMenuItem(
                  value: 'call',
                  child: Row(
                    children: [
                      const Icon(Icons.phone_outlined),
                      const SizedBox(width: 8),
                      Text(strings.call),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'sms',
                  child: Row(
                    children: [
                      const Icon(Icons.sms_outlined),
                      const SizedBox(width: 8),
                      Text(strings.sms),
                    ],
                  ),
                ),
              ],
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, color: debtColor),
                    const SizedBox(width: 8),
                    Text(strings.delete, style: TextStyle(color: debtColor)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Balance Card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: balanceColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: balanceColor.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                Text(
                  statusText,
                  style: AppTextStyles.labelLarge.copyWith(color: balanceColor),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyUtils.formatCurrency(_customer.absoluteBalance),
                    style: AppTextStyles.displaySmall.copyWith(color: balanceColor),
                  ),
                ),
                if (_customer.phone != null && _customer.phone!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _customer.phone!,
                    style: AppTextStyles.customerPhone.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (_customer.address != null && _customer.address!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    _customer.address!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),

          // Primary Debt / Payment Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: AppPrimaryButton(
                    label: strings.navAddDebt,
                    icon: Icons.arrow_upward_rounded,
                    backgroundColor: debtColor,
                    onPressed: () =>
                        _openAddTransaction(AppConstants.transactionTypeCredit),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppPrimaryButton(
                    label: strings.navRecordPayment,
                    icon: Icons.arrow_downward_rounded,
                    backgroundColor: paymentColor,
                    onPressed: () =>
                        _openAddTransaction(AppConstants.transactionTypeDebit),
                  ),
                ),
              ],
            ),
          ),

          // Secondary Practical Actions (Statement PDF / WhatsApp / Share)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: AppSecondaryButton(
                    label: strings.t('كشف الحساب PDF', 'Statement PDF'),
                    icon: Icons.picture_as_pdf_outlined,
                    onPressed: () {
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => AccountStatementScreen(initialCustomer: _customer),
                        ),
                      ).then((_) => _refresh());
                    },
                  ),
                ),
                const SizedBox(width: 8),
                AppIconButton(
                  tooltip: strings.whatsapp,
                  icon: Icons.chat_outlined,
                  color: paymentColor,
                  onPressed: (_customer.phone?.trim().isNotEmpty ?? false)
                      ? () async {
                          final msg = ShareService.formatBalanceMessage(
                            business: ref.read(businessProvider).currentBusiness,
                            customer: _customer,
                            isArabic: strings.isArabic,
                          );
                          final ok = await ShareService.launchWhatsApp(
                            phone: _customer.phone,
                            message: msg,
                          );
                          if (!ok && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  strings.t(
                                    'تعذّر فتح واتساب — تأكد من رقم الهاتف وتثبيت التطبيق',
                                    'Could not open WhatsApp — check phone number',
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      : null,
                ),
                AppIconButton(
                  tooltip: strings.share,
                  icon: Icons.share_outlined,
                  onPressed: () async {
                    final msg = ShareService.formatBalanceMessage(
                      business: ref.read(businessProvider).currentBusiness,
                      customer: _customer,
                      isArabic: strings.isArabic,
                    );
                    await ShareService.shareText(msg);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Transactions List
          Expanded(
            child: _isLoading
                ? ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, __) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LoadingSkeleton(
                        width: double.infinity,
                        height: 68,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refresh,
                    child: _transactions.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 48),
                              EmptyState(
                                icon: Icons.receipt_long_outlined,
                                iconSize: 56,
                                title: strings.noTransactions,
                                subtitle: strings.t(
                                  'اضغط على "إضافة دين" أو "تسجيل سداد" لتسجيل أول عملية',
                                  'Tap "Add Debt" or "Record Payment" to add the first entry',
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: _transactions.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final tx = _transactions[index];
                              final color = tx.isCredit ? debtColor : paymentColor;
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: color.withValues(alpha: 0.12),
                                    child: Icon(
                                      tx.isCredit
                                          ? Icons.arrow_upward_rounded
                                          : Icons.arrow_downward_rounded,
                                      color: color,
                                    ),
                                  ),
                                  title: Text(
                                    tx.isCredit ? strings.debtLabel : strings.paymentLabel,
                                    style: AppTextStyles.titleSmall,
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppDateUtils.formatTimestamp(tx.transactionDate),
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      if (tx.description != null &&
                                          tx.description!.trim().isNotEmpty)
                                        Text(
                                          tx.description!.trim(),
                                          style: AppTextStyles.bodySmall,
                                        ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        CurrencyUtils.formatCurrency(tx.amount),
                                        style: AppTextStyles.transactionAmount.copyWith(
                                          color: color,
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (action) async {
                                          final business =
                                              ref.read(businessProvider).currentBusiness;
                                          if (action == 'pdf') {
                                            final file = await AlkamlyPdfService
                                                .generateTransactionReceipt(
                                              business: business,
                                              customer: _customer,
                                              transaction: tx,
                                            );
                                            await ShareService.sharePdf(
                                              file,
                                              subject: _customer.name,
                                            );
                                          } else if (action == 'share' ||
                                              action == 'wa') {
                                            final msg =
                                                ShareService.formatTransactionMessage(
                                              business: business,
                                              customer: _customer,
                                              transaction: tx,
                                              isArabic: strings.isArabic,
                                            );
                                            if (action == 'wa') {
                                              final ok = await ShareService.launchWhatsApp(
                                                phone: _customer.phone,
                                                message: msg,
                                              );
                                              if (!ok && mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      strings.t(
                                                        'تعذّر فتح واتساب',
                                                        'Could not launch WhatsApp',
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              }
                                            } else {
                                              await ShareService.shareText(msg);
                                            }
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          PopupMenuItem(
                                            value: 'pdf',
                                            child: Text(
                                              strings.t('إيصال PDF', 'PDF Receipt'),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'share',
                                            child: Text(strings.share),
                                          ),
                                          if (_customer.phone?.trim().isNotEmpty ?? false)
                                            PopupMenuItem(
                                              value: 'wa',
                                              child: Text(strings.whatsapp),
                                            ),
                                        ],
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
      ),
    );
  }
}
