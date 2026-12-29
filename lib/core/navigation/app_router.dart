import 'package:flutter/material.dart';

import '../../domain/entities/customer.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/customers/customer_list_screen.dart';
import '../../presentation/screens/customers/customer_detail_screen.dart';
import '../../presentation/screens/customers/add_customer_screen.dart';
import '../../presentation/screens/transactions/add_transaction_screen.dart';
import '../../presentation/screens/settings/backup_restore_screen.dart';
import '../../presentation/screens/settings/business_profile_screen.dart';
import 'app_routes.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
      case Routes.home:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
      case Routes.customerList:
        return MaterialPageRoute(
          builder: (_) => const CustomerListScreen(),
          settings: settings,
        );
      case Routes.customerDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        final customer = args?['customer'] as Customer?;
        if (customer == null) return _errorRoute('بيانات العميل غير متاحة');
        return MaterialPageRoute(
          builder: (_) => CustomerDetailScreen(customer: customer),
          settings: settings,
        );
      case Routes.addCustomer:
        return MaterialPageRoute(
          builder: (_) => const AddCustomerScreen(),
          settings: settings,
        );
      case Routes.addTransaction:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => AddTransactionScreen(
            customer: args?['customer'] as Customer?,
            initialType: args?['initialType'] as String?,
          ),
          settings: settings,
        );
      case Routes.backupRestore:
        return MaterialPageRoute(
          builder: (_) => const BackupRestoreScreen(),
          settings: settings,
        );
      case Routes.businessProfile:
        return MaterialPageRoute(
          builder: (_) => const BusinessProfileScreen(),
          settings: settings,
        );
      default:
        return _errorRoute('الصفحة غير موجودة: ${settings.name}');
    }
  }

  static Route<dynamic> _errorRoute(String message) {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('خطأ')),
        body: Center(child: Text(message)),
      ),
    );
  }
}
