import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/local/database/dao/customer_dao.dart';
import '../../data/datasources/local/database/dao/expense_dao.dart';
import '../../data/datasources/local/database/dao/item_dao.dart';
import '../../data/datasources/local/database/dao/invoice_dao.dart';
import '../../data/datasources/local/database/dao/invoice_item_dao.dart';
import '../../data/datasources/local/database/dao/reminder_dao.dart';
import '../../data/datasources/local/database/dao/transaction_dao.dart';
import '../../data/repositories/customer_repository_impl.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../data/repositories/item_repository_impl.dart';
import '../../data/repositories/invoice_repository_impl.dart';
import '../../data/repositories/reminder_repository_impl.dart';
import '../../data/repositories/reports_repository_impl.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/repositories/invoice_repository.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../../domain/repositories/reports_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/customer/add_customer.dart';
import '../../domain/usecases/customer/delete_customer.dart';
import '../../domain/usecases/customer/get_customer_by_id.dart';
import '../../domain/usecases/customer/get_customers.dart';
import '../../domain/usecases/customer/search_customers.dart';
import '../../domain/usecases/customer/update_customer.dart';
import '../../domain/usecases/transaction/add_transaction.dart';
import '../../domain/usecases/transaction/get_transactions.dart';
import '../../domain/usecases/transaction/get_transactions_by_customer.dart';

final customerDaoProvider = Provider<CustomerDao>((ref) => CustomerDao());
final reminderDaoProvider = Provider<ReminderDao>((ref) => ReminderDao());
final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepositoryImpl(ref.read(reminderDaoProvider));
});

final invoiceDaoProvider = Provider<InvoiceDao>((ref) => InvoiceDao());
final invoiceItemDaoProvider = Provider<InvoiceItemDao>((ref) => InvoiceItemDao());
final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  return InvoiceRepositoryImpl(
    ref.read(invoiceDaoProvider),
    ref.read(invoiceItemDaoProvider),
  );
});

final itemDaoProvider = Provider<ItemDao>((ref) => ItemDao());
final itemRepositoryProvider = Provider<ItemRepository>((ref) {
  return ItemRepositoryImpl(ref.read(itemDaoProvider));
});

final expenseDaoProvider = Provider<ExpenseDao>((ref) => ExpenseDao());
final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepositoryImpl(ref.read(expenseDaoProvider));
});

final transactionDaoProvider =
    Provider<TransactionDao>((ref) => TransactionDao());

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepositoryImpl(ref.read(customerDaoProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(ref.read(transactionDaoProvider));
});

final addCustomerUseCaseProvider = Provider<AddCustomer>((ref) {
  return AddCustomer(ref.read(customerRepositoryProvider));
});

final getCustomersUseCaseProvider = Provider<GetCustomers>((ref) {
  return GetCustomers(ref.read(customerRepositoryProvider));
});

final getCustomerByIdUseCaseProvider = Provider<GetCustomerById>((ref) {
  return GetCustomerById(ref.read(customerRepositoryProvider));
});

final updateCustomerUseCaseProvider = Provider<UpdateCustomer>((ref) {
  return UpdateCustomer(ref.read(customerRepositoryProvider));
});

final deleteCustomerUseCaseProvider = Provider<DeleteCustomer>((ref) {
  return DeleteCustomer(ref.read(customerRepositoryProvider));
});

final searchCustomersUseCaseProvider = Provider<SearchCustomers>((ref) {
  return SearchCustomers(ref.read(customerRepositoryProvider));
});

final addTransactionUseCaseProvider = Provider<AddTransaction>((ref) {
  return AddTransaction(ref.read(transactionRepositoryProvider));
});

final getTransactionsUseCaseProvider = Provider<GetTransactions>((ref) {
  return GetTransactions(ref.read(transactionRepositoryProvider));
});

final getTransactionsByCustomerUseCaseProvider =
    Provider<GetTransactionsByCustomer>((ref) {
  return GetTransactionsByCustomer(ref.read(transactionRepositoryProvider));
});

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepositoryImpl(
    customerDao: ref.read(customerDaoProvider),
    transactionDao: ref.read(transactionDaoProvider),
    invoiceDao: ref.read(invoiceDaoProvider),
    expenseDao: ref.read(expenseDaoProvider),
    itemDao: ref.read(itemDaoProvider),
  );
});
