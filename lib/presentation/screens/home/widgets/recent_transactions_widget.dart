import 'package:flutter/material.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/theme/text_styles.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../domain/entities/customer.dart';
import '../../../../domain/entities/transaction.dart';

class RecentTransactionsWidget extends StatelessWidget {
  final List<Transaction> transactions;
  final List<Customer> customers;
  final void Function(Transaction transaction, Customer? customer)? onTapTransaction;

  const RecentTransactionsWidget({
    super.key,
    required this.transactions,
    required this.customers,
    this.onTapTransaction,
  });

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;
    final paymentColor = isDark ? AppColors.successLight : AppColors.success;

    if (transactions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          child: Center(
            child: Column(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 44,
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 10),
                Text(
                  strings.noTransactions,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final customerMap = <int, Customer>{
      for (final c in customers)
        if (c.id != null) c.id!: c,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: transactions.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final transaction = transactions[index];
          final customer = customerMap[transaction.customerId];
          final color = transaction.isCredit ? debtColor : paymentColor;
          final typeText = transaction.isCredit ? strings.debtLabel : strings.paymentLabel;

          return ListTile(
            onTap: onTapTransaction == null
                ? null
                : () => onTapTransaction!(transaction, customer),
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(
                transaction.isCredit
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                color: color,
                size: 20,
              ),
            ),
            title: Text(
              customer?.name ?? strings.t('عميل غير معروف', 'Unknown customer'),
              style: AppTextStyles.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '$typeText • ${AppDateUtils.formatTimestamp(transaction.transactionDate)}'
              '${(transaction.description?.trim().isNotEmpty ?? false) ? ' • ${transaction.description!.trim()}' : ''}',
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              CurrencyUtils.formatCurrency(transaction.amount),
              style: AppTextStyles.transactionAmount.copyWith(color: color),
            ),
          );
        },
      ),
    );
  }
}
