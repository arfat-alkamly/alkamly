import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

/// Currency formatting for Yemeni rial amounts.
class CurrencyUtils {
  CurrencyUtils._();

  static String formatCurrency(
    double amount, {
    String? symbol,
    int? decimalPlaces,
    bool showSymbol = true,
  }) {
    final currencySymbol = symbol ?? AppConstants.defaultCurrencySymbol;
    final decimals = decimalPlaces ?? AppConstants.currencyDecimalPlaces;
    final formatter = NumberFormat.currency(
      symbol: showSymbol ? '$currencySymbol ' : '',
      decimalDigits: decimals,
      locale: 'en_US',
    );
    return formatter.format(amount);
  }

  static String formatAmount(double amount, {int? decimalPlaces}) {
    return formatCurrency(
      amount,
      decimalPlaces: decimalPlaces,
      showSymbol: false,
    );
  }

  /// Compact general-purpose formatting (thousands and millions, not INR lakhs).
  static String formatIndianCurrency(
    double amount, {
    String? symbol,
    bool showSymbol = true,
  }) {
    final currencySymbol = symbol ?? AppConstants.defaultCurrencySymbol;
    final absAmount = amount.abs();
    final negative = amount < 0;
    final value = absAmount >= 1000000000
        ? '${(absAmount / 1000000000).toStringAsFixed(2)}B'
        : absAmount >= 1000000
            ? '${(absAmount / 1000000).toStringAsFixed(2)}M'
            : absAmount >= 1000
                ? '${(absAmount / 1000).toStringAsFixed(2)}K'
                : absAmount.toStringAsFixed(AppConstants.currencyDecimalPlaces);
    return '${negative ? '-' : ''}${showSymbol ? '$currencySymbol ' : ''}$value';
  }

  static String formatWithCommas(double amount) {
    return NumberFormat('#,##0', 'en_US').format(amount);
  }

  static double parseCurrency(String currencyString) {
    try {
      final cleaned = currencyString
          .replaceAll(AppConstants.defaultCurrencySymbol, '')
          .replaceAll('ر.ي', '')
          .replaceAll(',', '')
          .trim();
      return double.parse(cleaned);
    } catch (_) {
      return 0;
    }
  }

  static double roundAmount(double amount, {int decimalPlaces = 0}) {
    final factor = pow(10, decimalPlaces).toDouble();
    return (amount * factor).round() / factor;
  }

  static bool isValidAmount(double amount) =>
      amount >= AppConstants.minTransactionAmount &&
      amount <= AppConstants.maxTransactionAmount;

  static double abs(double amount) => amount.abs();

  /// Compact value used in dashboard cards.
  static String formatCompact(double amount, {String? symbol}) {
    final currencySymbol = symbol ?? AppConstants.defaultCurrencySymbol;
    final absAmount = amount.abs();
    final value = absAmount >= 1000000000
        ? '${(absAmount / 1000000000).toStringAsFixed(1)}B'
        : absAmount >= 1000000
            ? '${(absAmount / 1000000).toStringAsFixed(1)}M'
            : absAmount >= 1000
                ? '${(absAmount / 1000).toStringAsFixed(1)}K'
                : formatWithCommas(absAmount);
    return '${amount < 0 ? '-' : ''}$currencySymbol $value';
  }

  static double calculatePercentage(double value, double total) =>
      total == 0 ? 0 : (value / total) * 100;

  static double calculateAmountFromPercentage(double total, double percentage) =>
      (total * percentage) / 100;

  static double addGst(double amount, double gstRate) =>
      amount + calculateAmountFromPercentage(amount, gstRate);

  static double calculateGstFromTotal(double totalAmount, double gstRate) =>
      totalAmount - (totalAmount / (1 + (gstRate / 100)));

  static double getBaseAmount(double totalAmount, double gstRate) =>
      totalAmount / (1 + (gstRate / 100));
}

num pow(num x, num exponent) {
  if (exponent == 0) return 1;
  if (exponent == 1) return x;
  num result = 1;
  for (int i = 0; i < exponent; i++) {
    result *= x;
  }
  return result;
}
