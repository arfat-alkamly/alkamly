/// Application-wide constants for Alkamly Ledger.
class AppConstants {
  AppConstants._();

  // Brand
  static const String appName = 'تموينات الكاملي';
  static const String appTagline = 'دفتر حساباتك، أوضح وأسهل';
  static const String appVersion = '1.0.0';

  // Database: keep the existing filename to preserve data from earlier builds.
  static const String databaseName = 'hisaab.db';
  static const int databaseVersion = 1;

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  // Dates
  static const String defaultDateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy hh:mm a';
  static const String timeFormat = 'hh:mm a';
  static const String monthYearFormat = 'MMMM yyyy';
  static const String reportDateFormat = 'dd-MM-yyyy';

  // Yemen currency
  static const String defaultCurrencySymbol = 'ر.ي';
  static const String defaultCurrencyCode = 'YER';
  static const int currencyDecimalPlaces = 0;

  // Languages
  static const String defaultLanguage = 'ar';
  static const List<String> supportedLanguages = ['ar', 'en'];

  // Validation
  static const int minPhoneNumberLength = 7;
  static const int maxPhoneNumberLength = 15;
  static const int minCustomerNameLength = 2;
  static const int maxCustomerNameLength = 100;
  static const int maxDescriptionLength = 500;
  static const double minTransactionAmount = 1;
  static const double maxTransactionAmount = 999999999999;

  // PIN Security
  static const int pinLength = 4;
  static const int maxPinAttempts = 3;
  static const int pinLockoutDuration = 300;

  // Backup
  static const String backupFileExtension = '.backup';
  static const String backupFolderName = 'Alkamly_Backups';
  static const int maxBackupFiles = 10;
  static const int autoBackupIntervalDays = 1;

  // Cache
  static const int reportCacheExpiryHours = 24;
  static const int imageCacheSizeMB = 100;

  // Limits
  static const int maxCustomersPerBusiness = 10000;
  static const int maxTransactionsPerCustomer = 100000;
  static const int maxInvoiceItemsPerInvoice = 100;
  static const int maxBusinessBooks = 10;

  // UI
  static const double defaultPadding = 16;
  static const double smallPadding = 8;
  static const double largePadding = 24;
  static const double cardElevation = 2;
  static const double dialogElevation = 8;
  static const double borderRadius = 8;
  static const double cardBorderRadius = 12;

  // Animation
  static const int defaultAnimationDuration = 300;
  static const int fastAnimationDuration = 150;
  static const int slowAnimationDuration = 500;

  // Messages
  static const int snackbarDuration = 3;
  static const int errorSnackbarDuration = 5;
  static const String genericErrorMessage = 'حدث خطأ. حاول مرة أخرى.';
  static const String networkErrorMessage = 'لا يوجد اتصال بالإنترنت.';
  static const String databaseErrorMessage = 'حدث خطأ في قاعدة البيانات.';
  static const String validationErrorMessage = 'يرجى مراجعة البيانات المدخلة.';
  static const String saveSuccessMessage = 'تم الحفظ بنجاح';
  static const String updateSuccessMessage = 'تم التحديث بنجاح';
  static const String deleteSuccessMessage = 'تم الحذف بنجاح';
  static const String backupSuccessMessage = 'تم إنشاء النسخة الاحتياطية';
  static const String restoreSuccessMessage = 'تم استعادة البيانات';

  // PDF
  static const String pdfDateFormat = 'dd-MM-yyyy';
  static const double pdfPageMargin = 40;
  static const String defaultPdfFontFamily = 'Helvetica';

  // Invoice
  static const String invoiceNumberPrefix = 'ALK';
  static const int invoiceNumberLength = 6;
  static const int defaultPaymentTermsDays = 0;

  // Stock
  static const double defaultLowStockThreshold = 10;

  // Communication
  static const String whatsappBaseUrl = 'https://wa.me/';
  static const String whatsappBusinessUrl = 'https://api.whatsapp.com/send';
  static const String smsScheme = 'sms:';
  static const String emailScheme = 'mailto:';
  static const String supportEmail = '';

  // Patterns
  static const String phoneNumberPattern = r'^[0-9]{7,15}$';
  static const String emailPattern =
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';
  static const String gstinPattern = r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$';
  static const String panPattern = r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$';
  static const String numberOnlyPattern = r'^[0-9]+$';
  static const String alphaNumericPattern = r'^[a-zA-Z0-9]+$';

  // Settings Keys
  static const String settingsKeyLanguage = 'app_language';
  static const String settingsKeyCurrency = 'currency_symbol';
  static const String settingsKeyDateFormat = 'date_format';
  static const String settingsKeyThemeMode = 'theme_mode';
  static const String settingsKeyPinEnabled = 'enable_pin_lock';
  static const String settingsKeyBiometricEnabled = 'enable_biometric';
  static const String settingsKeyAutoBackup = 'auto_backup_enabled';
  static const String settingsKeyBackupFrequency = 'backup_frequency';
  static const String settingsKeyNotifications = 'notification_enabled';
  static const String settingsKeyFirstTimeSetup = 'first_time_setup_completed';
  static const String settingsKeyDefaultBusinessId = 'default_business_id';

  // Transaction Types
  static const String transactionTypeCredit = 'CREDIT';
  static const String transactionTypeDebit = 'DEBIT';

  static const List<String> paymentModes = [
    'CASH', 'BANK_TRANSFER', 'OTHER',
  ];

  static const String invoiceStatusPaid = 'PAID';
  static const String invoiceStatusUnpaid = 'UNPAID';
  static const String invoiceStatusPartial = 'PARTIAL';
  static const String invoiceStatusCancelled = 'CANCELLED';

  static const List<String> expenseCategories = [
    'RENT', 'SALARY', 'ELECTRICITY', 'WATER', 'INTERNET', 'PHONE',
    'TRANSPORTATION', 'OFFICE_SUPPLIES', 'MAINTENANCE', 'MARKETING',
    'INSURANCE', 'TAXES', 'OTHER',
  ];

  static const List<String> itemUnits = [
    'PCS', 'KG', 'GM', 'LITER', 'ML', 'METER', 'CM', 'BOX', 'PACKET',
    'DOZEN', 'OTHER',
  ];

  // Retained for compatibility with existing tax models; disabled by default for Yemen.
  static const List<double> gstRates = [0, 5, 12, 18, 28];

  static const String reminderChannelWhatsapp = 'WHATSAPP';
  static const String reminderChannelSMS = 'SMS';
  static const String reminderChannelBoth = 'BOTH';
  static const String reminderTypePayment = 'PAYMENT';
  static const String reminderTypeFollowup = 'FOLLOWUP';
  static const String reminderTypeCustom = 'CUSTOM';

  static const String reportTypeLedger = 'LEDGER';
  static const String reportTypeProfitLoss = 'PROFIT_LOSS';
  static const String reportTypeBalanceSheet = 'BALANCE_SHEET';
  static const String reportTypeDaybook = 'DAYBOOK';
  static const String reportTypeSales = 'SALES';
  static const String reportTypePurchase = 'PURCHASE';
  static const String reportTypeExpense = 'EXPENSE';
  static const String reportTypeItemWise = 'ITEM_WISE';

  static const String themeModeLight = 'LIGHT';
  static const String themeModeDark = 'DARK';
  static const String themeModeSystem = 'SYSTEM';
  static const String backupFrequencyDaily = 'DAILY';
  static const String backupFrequencyWeekly = 'WEEKLY';
  static const String backupFrequencyMonthly = 'MONTHLY';
  static const String backupFrequencyManual = 'MANUAL';
  static const String recurrenceDaily = 'DAILY';
  static const String recurrenceWeekly = 'WEEKLY';
  static const String recurrenceMonthly = 'MONTHLY';
  static const String recurrenceYearly = 'YEARLY';
}
