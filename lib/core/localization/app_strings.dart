import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../presentation/providers/settings_provider.dart';

/// Lightweight bilingual (Arabic default RTL + English LTR) string helper.
/// Avoids fragile codegen while keeping every screen consistently localized.
class AppStrings {
  final String languageCode;

  const AppStrings(this.languageCode);

  bool get isArabic => languageCode != 'en';

  static AppStrings of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppStrings(code);
  }

  String t(String ar, String en) => isArabic ? ar : en;

  // Brand
  String get appName => t('تموينات الكاملي', 'Alkamly Store');
  String get appTagline => t('دفتر الديون والحسابات', 'Offline Debt Ledger');
  String get offlineBadge => t('يعمل دون اتصال', 'Offline-first');
  String get currencyCode => t('ر.ي', 'YER');

  // Drawer (exact 13 required items)
  String get navHome => t('الرئيسية', 'Home');
  String get navCustomers => t('العملاء', 'Customers');
  String get navAddDebt => t('إضافة دين', 'Add Debt');
  String get navRecordPayment => t('تسجيل سداد', 'Record Payment');
  String get navTransactions => t('سجل العمليات', 'Transactions');
  String get navStatement => t('كشف الحساب', 'Account Statement');
  String get navReports => t('التقارير', 'Reports');
  String get navReceipts => t('الفواتير والإيصالات', 'Receipts & Invoices');
  String get navReminders => t('التذكيرات والتنبيهات', 'Reminders & Alerts');
  String get navBackup => t('النسخ الاحتياطي والاستعادة', 'Backup & Restore');
  String get navSettings => t('إعدادات التطبيق', 'App Settings');
  String get navShopInfo => t('معلومات تموينات الكاملي', 'Alkamly Store Info');
  String get navDeveloperInfo => t('معلومات المطور', 'Developer Info');

  // Dashboard
  String get totalDueToYou => t('إجمالي الديون لك', 'Total Due to You');
  String get totalCreditBalance => t('أرصدة دائنة للعملاء', 'Customer Credits');
  String get netBalance => t('صافي الرصيد', 'Net Balance');
  String get customersCount => t('العملاء', 'Customers');
  String get debtorsCount => t('المدينون', 'Debtors');
  String get transactionsCount => t('العمليات', 'Transactions');
  String get overdueCount => t('متأخرة', 'Overdue');
  String get quickActions => t('إجراءات سريعة', 'Quick Actions');
  String get topDebtors => t('أكبر المدينين', 'Top Debtors');
  String get overdueReminders => t('تذكيرات متأخرة', 'Overdue Reminders');
  String get recentTransactions => t('آخر العمليات', 'Recent Transactions');
  String get viewAll => t('عرض الكل', 'View All');
  String get noDebtors => t('لا توجد ديون قائمة حالياً', 'No outstanding debts');
  String get noOverdue => t('لا توجد تذكيرات متأخرة', 'No overdue reminders');
  String get noTransactions => t('لا توجد عمليات بعد', 'No transactions yet');
  String get retry => t('إعادة المحاولة', 'Retry');
  String get cancel => t('إلغاء', 'Cancel');
  String get delete => t('حذف', 'Delete');
  String get save => t('حفظ', 'Save');
  String get edit => t('تعديل', 'Edit');
  String get share => t('مشاركة', 'Share');
  String get whatsapp => t('واتساب', 'WhatsApp');
  String get call => t('اتصال', 'Call');
  String get sms => t('رسالة', 'SMS');
  String get pdf => t('PDF', 'PDF');

  // Customers
  String get addCustomer => t('إضافة عميل', 'Add Customer');
  String get editCustomer => t('تعديل بيانات العميل', 'Edit Customer');
  String get searchCustomersHint => t('ابحث بالاسم أو رقم الهاتف...', 'Search by name or phone...');
  String get filterAll => t('الكل', 'All');
  String get filterDebtors => t('عليهم دين', 'Debtors');
  String get filterCredit => t('لهم رصيد', 'Credits');
  String get filterSettled => t('تمت التصفية', 'Settled');
  String get sortHighestDebt => t('الأعلى مديونية', 'Highest Debt');
  String get sortLowestDebt => t('الأقل مديونية', 'Lowest Debt');
  String get sortName => t('الاسم', 'Name');
  String get sortNewest => t('الأحدث', 'Newest');
  String get statusDue => t('مستحق لك', 'Due to you');
  String get statusCredit => t('رصيد للعميل', 'Customer credit');
  String get statusSettled => t('تمت التصفية', 'Settled');
  String get noCustomersTitle => t('لا يوجد عملاء بعد', 'No customers yet');
  String get noCustomersSubtitle =>
      t('أضف أول عميل لبدء تسجيل الديون والسداد', 'Add your first customer to start tracking debts');
  String get noSearchResults => t('لا توجد نتائج مطابقة للبحث', 'No matching results');

  // Transactions
  String get debtLabel => t('دين (عليه)', 'Debt (You Gave)');
  String get paymentLabel => t('سداد (دفع)', 'Payment (You Got)');
  String get paymentModeLabel => t('طريقة الدفع', 'Payment Mode');
  String get amountLabel => t('المبلغ *', 'Amount *');
  String get descriptionLabel => t('البيان / ملاحظة', 'Description / Note');
  String get selectCustomerLabel => t('اختر العميل *', 'Select Customer *');
  String get saveTransaction => t('حفظ العملية', 'Save Transaction');
  String paymentModeText(String? mode) {
    switch (mode) {
      case 'CASH':
        return t('نقدي', 'Cash');
      case 'BANK_TRANSFER':
        return t('تحويل بنكي', 'Bank Transfer');
      case 'OTHER':
        return t('أخرى', 'Other');
      default:
        return mode ?? t('غير محدد', 'Unspecified');
    }
  }
}

final appStringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(settingsProvider.select((s) => s.settings.language));
  return AppStrings(lang);
});
