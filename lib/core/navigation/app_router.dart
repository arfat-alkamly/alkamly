import 'package:flutter/material.dart';

import '../../domain/entities/customer.dart';
import '../../presentation/screens/customers/add_customer_screen.dart';
import '../../presentation/screens/customers/customer_detail_screen.dart';
import '../../presentation/screens/customers/customer_list_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/invoices/receipts_screen.dart';
import '../../presentation/screens/reminders/reminders_hub_screen.dart';
import '../../presentation/screens/reports/period_reports_screen.dart';
import '../../presentation/screens/settings/backup_restore_screen.dart';
import '../../presentation/screens/settings/business_profile_screen.dart';
import '../../presentation/screens/settings/developer_info_screen.dart';
import '../../presentation/screens/settings/settings_screen.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/statements/account_statement_screen.dart';
import '../../presentation/screens/transactions/add_transaction_screen.dart';
import '../../presentation/screens/transactions/transaction_list_screen.dart';
import 'app_routes.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.splash:
        return MaterialPageRoute<void>(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
      case Routes.home:
        return MaterialPageRoute<void>(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
      case Routes.customerList:
        return MaterialPageRoute<void>(
          builder: (_) => const CustomerListScreen(),
          settings: settings,
        );
      case Routes.customerDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        final customer = args?['customer'] as Customer?;
        if (customer == null) return _errorRoute('بيانات العميل غير متاحة');
        return MaterialPageRoute<void>(
          builder: (_) => CustomerDetailScreen(customer: customer),
          settings: settings,
        );
      case Routes.addCustomer:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          builder: (_) => AddCustomerScreen(customer: args?['customer'] as Customer?),
          settings: settings,
        );
      case Routes.transactionList:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          builder: (_) => TransactionListScreen(customerId: args?['customerId'] as int?),
          settings: settings,
        );
      case Routes.addTransaction:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          builder: (_) => AddTransactionScreen(
            customer: args?['customer'] as Customer?,
            initialType: args?['initialType'] as String?,
          ),
          settings: settings,
        );
      case Routes.ledgerReport:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          builder: (_) => AccountStatementScreen(
            initialCustomer: args?['customer'] as Customer?,
          ),
          settings: settings,
        );
      case Routes.reportsDashboard:
        return MaterialPageRoute<void>(
          builder: (_) => const PeriodReportsScreen(),
          settings: settings,
        );
      case Routes.invoiceList:
        return MaterialPageRoute<void>(
          builder: (_) => const ReceiptsScreen(),
          settings: settings,
        );
      case Routes.reminderList:
        return MaterialPageRoute<void>(
          builder: (_) => const RemindersHubScreen(),
          settings: settings,
        );
      case Routes.backupRestore:
        return MaterialPageRoute<void>(
          builder: (_) => const BackupRestoreScreen(),
          settings: settings,
        );
      case Routes.settings:
        return MaterialPageRoute<void>(
          builder: (_) => const SettingsScreen(),
          settings: settings,
        );
      case Routes.businessProfile:
        return MaterialPageRoute<void>(
          builder: (_) => const BusinessProfileScreen(),
          settings: settings,
        );
      case Routes.about:
        return MaterialPageRoute<void>(
          builder: (_) => const DeveloperInfoScreen(),
          settings: settings,
        );
      default:
        return _errorRoute('الصفحة غير موجودة: ${settings.name}');
    }
  }

  static Route<dynamic> _errorRoute(String message) {
    return MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('خطأ')),
        body: Center(child: Text(message)),
      ),
    );
  }
}
