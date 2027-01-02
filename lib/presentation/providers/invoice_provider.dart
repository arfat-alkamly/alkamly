import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';

import '../../core/di/injection.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/entities/invoice_item.dart';
import '../../domain/repositories/invoice_repository.dart';

class InvoiceState {
  final List<Invoice> invoices;
  final Invoice? selectedInvoice;
  final bool isLoading;
  final String? error;

  const InvoiceState({
    this.invoices = const [],
    this.selectedInvoice,
    this.isLoading = false,
    this.error,
  });

  InvoiceState copyWith({
    List<Invoice>? invoices,
    Invoice? selectedInvoice,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearSelected = false,
  }) {
    return InvoiceState(
      invoices: invoices ?? this.invoices,
      selectedInvoice: clearSelected ? null : (selectedInvoice ?? this.selectedInvoice),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class InvoiceNotifier extends StateNotifier<InvoiceState> {
  InvoiceNotifier(this._repository) : super(const InvoiceState());

  final InvoiceRepository _repository;

  Future<void> loadAllInvoices({int? businessId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getInvoices(businessId ?? 1);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (invoices) => state = state.copyWith(isLoading: false, invoices: invoices),
    );
  }

  Future<void> loadCustomerInvoices(int customerId, {int businessId = 1}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getInvoicesByCustomer(
      businessId: businessId,
      customerId: customerId,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (invoices) => state = state.copyWith(isLoading: false, invoices: invoices),
    );
  }

  Future<void> loadInvoiceById(int invoiceId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getInvoiceById(invoiceId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (invoice) => state = state.copyWith(isLoading: false, selectedInvoice: invoice),
    );
  }

  Future<bool> addInvoice(Invoice invoice, {List<InvoiceItem> items = const []}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.createInvoice(invoice: invoice, items: items);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllInvoices(businessId: invoice.businessId);
        return true;
      },
    );
  }

  Future<bool> updateInvoice(Invoice invoice) async {
    if (invoice.id == null) {
      state = state.copyWith(error: 'Invoice ID is required');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    final paymentResult = await _repository.updateInvoicePayment(
      invoiceId: invoice.id!,
      paidAmount: invoice.paidAmount,
    );
    final paymentFailure = paymentResult.fold((failure) => failure, (_) => null);
    if (paymentFailure != null) {
      state = state.copyWith(isLoading: false, error: paymentFailure.message);
      return false;
    }

    final statusResult = await _repository.updateInvoiceStatus(
      invoiceId: invoice.id!,
      status: invoice.status,
    );
    return statusResult.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (updated) {
        state = state.copyWith(isLoading: false, selectedInvoice: updated);
        loadAllInvoices(businessId: invoice.businessId);
        return true;
      },
    );
  }

  Future<bool> deleteInvoice(int invoiceId, int businessId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.cancelInvoice(invoiceId);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllInvoices(businessId: businessId);
        return true;
      },
    );
  }

  Future<bool> updatePaymentStatus({
    required int invoiceId,
    required String paymentStatus,
    int? paidDate,
    int? businessId,
  }) async {
    final invoice = state.selectedInvoice;
    if (invoice == null || invoice.id != invoiceId) {
      await loadInvoiceById(invoiceId);
    }
    final current = state.selectedInvoice;
    if (current == null) return false;

    final paidAmount = paymentStatus == 'PAID' ? current.totalAmount : current.paidAmount;
    final paymentResult = await _repository.updateInvoicePayment(
      invoiceId: invoiceId,
      paidAmount: paidAmount,
    );
    final paymentFailure = paymentResult.fold((failure) => failure, (_) => null);
    if (paymentFailure != null) {
      state = state.copyWith(error: paymentFailure.message);
      return false;
    }

    final statusResult = await _repository.updateInvoiceStatus(
      invoiceId: invoiceId,
      status: paymentStatus == 'PENDING' ? 'UNPAID' : paymentStatus,
    );
    return statusResult.fold(
      (failure) {
        state = state.copyWith(error: failure.message);
        return false;
      },
      (updated) {
        state = state.copyWith(selectedInvoice: updated);
        if (businessId != null) loadAllInvoices(businessId: businessId);
        return true;
      },
    );
  }

  void clearError() => state = state.copyWith(clearError: true);
  void clearSelectedInvoice() => state = state.copyWith(clearSelected: true);

  List<Invoice> getInvoicesByStatus(String status) =>
      state.invoices.where((invoice) => invoice.status == status).toList();

  List<Invoice> get pendingInvoices => getInvoicesByStatus('UNPAID');
  List<Invoice> get paidInvoices => getInvoicesByStatus('PAID');
  List<Invoice> get partiallyPaidInvoices => getInvoicesByStatus('PARTIAL');
  List<Invoice> get overdueInvoices {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return state.invoices.where((invoice) =>
      invoice.dueDate != null && invoice.status != 'PAID' && invoice.dueDate! < now
    ).toList();
  }

  double get totalAmount =>
      state.invoices.fold(0.0, (sum, invoice) => sum + invoice.totalAmount);

  double get totalPaidAmount =>
      state.invoices.fold(0.0, (sum, invoice) => sum + invoice.paidAmount);

  double get totalPendingAmount =>
      state.invoices.fold(0.0, (sum, invoice) => sum + invoice.balanceAmount);
}

final invoiceProvider = StateNotifierProvider<InvoiceNotifier, InvoiceState>((ref) {
  return InvoiceNotifier(ref.read(invoiceRepositoryProvider));
});
