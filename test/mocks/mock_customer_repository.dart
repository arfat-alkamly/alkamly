import 'package:dartz/dartz.dart';
import 'package:alkamly_ledger/core/errors/failures.dart';
import 'package:alkamly_ledger/domain/entities/customer.dart';
import 'package:alkamly_ledger/domain/repositories/customer_repository.dart';

class MockCustomerRepository implements CustomerRepository {
  Customer? _mockCustomer;
  List<Customer>? _mockCustomers;
  Failure? _mockFailure;

  void setupAddCustomer(Customer customer) {
    _mockCustomer = customer;
  }

  void setupGetCustomers(List<Customer> customers) {
    _mockCustomers = customers;
  }

  void setupGetCustomerById(Customer customer) {
    _mockCustomer = customer;
  }

  void setupGetCustomerByIdNotFound() {
    _mockFailure = const NotFoundFailure(message: 'Customer not found');
  }

  void setupUpdateCustomer() {}
  void setupDeleteCustomer() {}

  void setupSearchCustomers(List<Customer> customers) {
    _mockCustomers = customers;
  }

  @override
  Future<Either<Failure, Customer>> addCustomer(Customer customer) async {
    final saved = _mockCustomer ?? customer;
    return Right(saved);
  }

  @override
  Future<Either<Failure, void>> deleteCustomer(int customerId) async =>
      const Right(null);

  @override
  Future<Either<Failure, Customer>> getCustomerById(int customerId) async {
    if (_mockCustomer != null) return Right(_mockCustomer!);
    if (_mockFailure != null) return Left(_mockFailure!);
    return const Left(NotFoundFailure(message: 'Customer not found'));
  }

  @override
  Future<Either<Failure, List<Customer>>> getCustomers({
    required int businessId,
    int? limit,
    int? offset,
  }) async {
    final customers = (_mockCustomers ?? const <Customer>[])
        .where((customer) => customer.businessId == businessId)
        .toList();
    final start = offset ?? 0;
    final end = limit == null ? customers.length : (start + limit).clamp(0, customers.length).toInt();
    return Right(customers.skip(start).take(end - start).toList());
  }

  @override
  Future<Either<Failure, List<Customer>>> searchCustomers({
    required int businessId,
    required String query,
  }) async {
    final customers = (_mockCustomers ?? const <Customer>[])
        .where((customer) =>
            customer.businessId == businessId &&
            (customer.name.toLowerCase().contains(query.toLowerCase()) ||
                (customer.phone?.contains(query) ?? false)))
        .toList();
    return Right(customers);
  }

  @override
  Future<Either<Failure, Customer>> updateCustomer(Customer customer) async =>
      Right(customer);

  @override
  Future<Either<Failure, List<Customer>>> getCustomersWithOutstanding({
    required int businessId,
  }) async =>
      Right((_mockCustomers ?? const <Customer>[])
          .where((c) => c.businessId == businessId && c.currentBalance > 0)
          .toList());

  @override
  Future<Either<Failure, List<Customer>>> getCustomersWithCredit({
    required int businessId,
  }) async =>
      Right((_mockCustomers ?? const <Customer>[])
          .where((c) => c.businessId == businessId && c.currentBalance < 0)
          .toList());

  @override
  Future<Either<Failure, int>> getCustomerCount({required int businessId}) async =>
      Right((_mockCustomers ?? const <Customer>[])
          .where((c) => c.businessId == businessId)
          .length);

  @override
  Future<Either<Failure, double>> getTotalReceivable({required int businessId}) async =>
      Right((_mockCustomers ?? const <Customer>[])
          .where((c) => c.businessId == businessId && c.currentBalance > 0)
          .fold(0.0, (sum, c) => sum + c.currentBalance));

  @override
  Future<Either<Failure, double>> getTotalPayable({required int businessId}) async =>
      Right((_mockCustomers ?? const <Customer>[])
          .where((c) => c.businessId == businessId && c.currentBalance < 0)
          .fold(0.0, (sum, c) => sum + c.currentBalance.abs()));
}
