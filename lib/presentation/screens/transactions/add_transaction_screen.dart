import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/injection.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/validation_utils.dart';
import '../../../domain/entities/customer.dart';
import '../../../domain/entities/transaction.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/common/app_buttons.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final Customer? customer;
  final String? initialType;

  const AddTransactionScreen({
    super.key,
    this.customer,
    this.initialType,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _transactionType = AppConstants.transactionTypeCredit;
  Customer? _selectedCustomer;
  String? _paymentMode = 'CASH';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomer = widget.customer;
    if (widget.initialType == AppConstants.transactionTypeCredit ||
        widget.initialType == AppConstants.transactionTypeDebit) {
      _transactionType = widget.initialType!;
    }
    if (widget.customer == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final businessId = ref.read(currentBusinessIdProvider);
        ref.read(customerListProvider.notifier).loadCustomers(businessId);
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTransaction() async {
    // Double-submit guard
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final strings = ref.read(appStringsProvider);
    if (_selectedCustomer?.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.t('اختر العميل أولاً', 'Please select a customer first'))),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final businessId = ref.read(currentBusinessIdProvider);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final normalizedAmount =
          _amountController.text.trim().replaceAll(',', '');
      final parsedAmount = double.parse(normalizedAmount);

      final transaction = Transaction(
        businessId: businessId,
        customerId: _selectedCustomer!.id!,
        transactionType: _transactionType,
        amount: parsedAmount,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        transactionDate: now,
        paymentMode: _paymentMode,
        createdAt: now,
        updatedAt: now,
      );

      final result = await ref.read(addTransactionUseCaseProvider)(transaction);

      if (!mounted) return;
      result.fold(
        (failure) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failure.message)),
          );
        },
        (saved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                strings.t('تم تسجيل العملية بنجاح', 'Transaction saved successfully'),
              ),
            ),
          );
          Navigator.pop(context, saved);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final customerState = ref.watch(customerListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;
    final activeColor =
        _transactionType == AppConstants.transactionTypeCredit ? debtColor : paymentColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _transactionType == AppConstants.transactionTypeCredit
              ? strings.navAddDebt
              : strings.navRecordPayment,
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    Expanded(
                      child: _TypeToggleButton(
                        label: strings.navAddDebt,
                        icon: Icons.arrow_upward_rounded,
                        color: debtColor,
                        selected: _transactionType == AppConstants.transactionTypeCredit,
                        onTap: _isSubmitting
                            ? null
                            : () => setState(
                                () => _transactionType = AppConstants.transactionTypeCredit),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _TypeToggleButton(
                        label: strings.navRecordPayment,
                        icon: Icons.arrow_downward_rounded,
                        color: paymentColor,
                        selected: _transactionType == AppConstants.transactionTypeDebit,
                        onTap: _isSubmitting
                            ? null
                            : () => setState(
                                () => _transactionType = AppConstants.transactionTypeDebit),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (widget.customer == null)
              DropdownButtonFormField<Customer>(
                initialValue: _selectedCustomer,
                decoration: InputDecoration(
                  labelText: strings.selectCustomerLabel,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                items: customerState.customers
                    .map(
                      (customer) => DropdownMenuItem(
                        value: customer,
                        child: Text(customer.name, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (customer) => setState(() => _selectedCustomer = customer),
                validator: (value) => value == null
                    ? strings.t('الرجاء اختيار العميل', 'Please select a customer')
                    : null,
              )
            else
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: activeColor.withValues(alpha: 0.12),
                    child: Icon(Icons.person_outline_rounded, color: activeColor),
                  ),
                  title: Text(_selectedCustomer!.name, style: AppTextStyles.customerName),
                  subtitle: _selectedCustomer!.phone != null
                      ? Text(_selectedCustomer!.phone!, style: AppTextStyles.customerPhone)
                      : null,
                ),
              ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _amountController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: strings.amountLabel,
                hintText: '0',
                prefixIcon: const Icon(Icons.payments_outlined),
                suffixText: strings.currencyCode,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: ValidationUtils.validateAmountField,
              autofocus: widget.customer != null,
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _paymentMode,
              decoration: InputDecoration(
                labelText: strings.paymentModeLabel,
                prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
              ),
              items: AppConstants.paymentModes
                  .map(
                    (mode) => DropdownMenuItem(
                      value: mode,
                      child: Text(strings.paymentModeText(mode)),
                    ),
                  )
                  .toList(),
              onChanged: _isSubmitting
                  ? null
                  : (mode) => setState(() => _paymentMode = mode),
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: strings.descriptionLabel,
                hintText: strings.t('أضف ملاحظة (اختياري)', 'Add a note (optional)'),
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
              maxLines: 2,
              validator: ValidationUtils.validateDescriptionField,
            ),

            const SizedBox(height: 28),

            AppPrimaryButton(
              label: strings.saveTransaction,
              icon: Icons.check_rounded,
              fullWidth: true,
              isLoading: _isSubmitting,
              backgroundColor: activeColor,
              onPressed: _saveTransaction,
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  const _TypeToggleButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? Colors.white : color),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: selected ? Colors.white : color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
