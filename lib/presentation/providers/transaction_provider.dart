import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/di/injection.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/transaction/get_transactions.dart';

/// Transaction list state
class TransactionListState {
  final List<Transaction> transactions;
  final bool isLoading;
  final String? error;

  const TransactionListState({
    this.transactions = const [],
    this.isLoading = false,
    this.error,
  });

  TransactionListState copyWith({
    List<Transaction>? transactions,
    bool? isLoading,
    String? error,
  }) {
    return TransactionListState(
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Transaction list provider
class TransactionListNotifier extends StateNotifier<TransactionListState> {
  TransactionListNotifier(this._getTransactions, this._repository)
      : super(const TransactionListState());

  final GetTransactions _getTransactions;
  final TransactionRepository _repository;

  Future<void> loadTransactions(int businessId) async {
    state = state.copyWith(isLoading: true, error: null);

    final result = await _getTransactions(businessId: businessId, limit: 50);

    result.fold(
      (failure) {
        state = state.copyWith(
          isLoading: false,
          error: failure.message,
        );
      },
      (transactions) {
        state = state.copyWith(
          transactions: transactions,
          isLoading: false,
          error: null,
        );
      },
    );
  }

  Future<bool> updateTransaction(Transaction transaction) async {
    final result = await _repository.updateTransaction(transaction);
    return result.fold((failure) {
      state = state.copyWith(error: failure.message);
      return false;
    }, (_) {
      loadTransactions(transaction.businessId);
      return true;
    });
  }

  Future<bool> deleteTransaction(int id, int businessId) async {
    final result = await _repository.deleteTransaction(id);
    return result.fold((failure) {
      state = state.copyWith(error: failure.message);
      return false;
    }, (_) {
      loadTransactions(businessId);
      return true;
    });
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final transactionListProvider =
    StateNotifierProvider<TransactionListNotifier, TransactionListState>((ref) {
  final getTransactions = ref.read(getTransactionsUseCaseProvider);
  final repository = ref.read(transactionRepositoryProvider);
  return TransactionListNotifier(getTransactions, repository);
});

/// Backwards-compatible provider name used by transaction screens.
final transactionProvider = transactionListProvider;
