import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/constants/app_constants.dart';
import 'package:hisaab/core/utils/currency_utils.dart';

void main() {
  group('Alkamly Yemen currency defaults', () {
    test('uses Yemeni rial as the default currency', () {
      expect(AppConstants.defaultCurrencyCode, 'YER');
      expect(AppConstants.defaultCurrencySymbol, 'ر.ي');
      expect(AppConstants.currencyDecimalPlaces, 0);
    });

    test('formats amounts with whole-rial precision by default', () {
      final formatted = CurrencyUtils.formatCurrency(1250);
      expect(formatted, contains('1,250'));
      expect(formatted, contains('ر.ي'));
    });

    test('parses a formatted Yemeni rial amount', () {
      expect(CurrencyUtils.parseCurrency('ر.ي 12,500'), 12500);
    });

    test('rounds to whole rials by default', () {
      expect(CurrencyUtils.roundAmount(1250.6), 1251);
    });

    test('rejects zero and negative ledger amounts', () {
      expect(CurrencyUtils.isValidAmount(0), isFalse);
      expect(CurrencyUtils.isValidAmount(-10), isFalse);
      expect(CurrencyUtils.isValidAmount(10), isTrue);
    });
  });
}
