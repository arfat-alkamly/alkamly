import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/injection.dart';
import '../../domain/entities/expense.dart';
import '../../domain/repositories/expense_repository.dart';

class ExpenseState {
  final List<Expense> expenses;
  final Expense? selectedExpense;
  final bool isLoading;
  final String? error;
  final String? selectedCategory;
  final int? startDate;
  final int? endDate;

  const ExpenseState({
    this.expenses = const [],
    this.selectedExpense,
    this.isLoading = false,
    this.error,
    this.selectedCategory,
    this.startDate,
    this.endDate,
  });

  ExpenseState copyWith({
    List<Expense>? expenses,
    Expense? selectedExpense,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearSelected = false,
    bool clearFilters = false,
  }) {
    return ExpenseState(
      expenses: expenses ?? this.expenses,
      selectedExpense: clearSelected ? null : (selectedExpense ?? this.selectedExpense),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      selectedCategory: clearFilters ? null : selectedCategory,
      startDate: clearFilters ? null : startDate,
      endDate: clearFilters ? null : endDate,
    );
  }
}

class ExpenseNotifier extends StateNotifier<ExpenseState> {
  ExpenseNotifier(this._repository) : super(const ExpenseState());

  final ExpenseRepository _repository;

  Future<void> loadAllExpenses({int? businessId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getExpenses(businessId ?? 1);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (expenses) => state = state.copyWith(isLoading: false, expenses: expenses, clearError: true),
    );
  }

  Future<void> loadExpenseById(int expenseId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getExpenseById(expenseId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (expense) => state = state.copyWith(isLoading: false, selectedExpense: expense),
    );
  }

  Future<void> loadExpensesByCategory(String category, {int? businessId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getExpensesByCategory(
      businessId: businessId ?? 1,
      category: category,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (expenses) => state = state.copyWith(isLoading: false, expenses: expenses),
    );
  }

  Future<void> loadExpensesByDateRange({
    required int startDate,
    required int endDate,
    int? businessId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getExpensesByDateRange(
      businessId: businessId ?? 1,
      startDate: startDate,
      endDate: endDate,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (expenses) => state = state.copyWith(
        isLoading: false,
        expenses: expenses,
      ),
    );
  }

  Future<bool> addExpense(Expense expense) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.addExpense(expense);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllExpenses(businessId: expense.businessId);
        return true;
      },
    );
  }

  Future<bool> updateExpense(Expense expense) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.updateExpense(expense);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllExpenses(businessId: expense.businessId);
        return true;
      },
    );
  }

  Future<bool> deleteExpense(int expenseId, int businessId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.deleteExpense(expenseId);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllExpenses(businessId: businessId);
        return true;
      },
    );
  }

  void clearFilters({int? businessId}) {
    state = state.copyWith(clearFilters: true);
    loadAllExpenses(businessId: businessId);
  }

  void clearError() => state = state.copyWith(clearError: true);
  void clearSelectedExpense() => state = state.copyWith(clearSelected: true);

  List<Expense> getExpensesByCategory(String category) =>
      state.expenses.where((expense) => expense.category == category).toList();

  double get totalExpenses =>
      state.expenses.fold(0.0, (sum, expense) => sum + expense.amount);

  double getTotalByCategory(String category) =>
      getExpensesByCategory(category).fold(0.0, (sum, expense) => sum + expense.amount);

  List<String> get categories =>
      state.expenses.map((expense) => expense.category).toSet().toList()..sort();

  List<Expense> get expensesSortedByDate {
    final expenses = List<Expense>.from(state.expenses);
    expenses.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
    return expenses;
  }

  List<Expense> get expensesSortedByAmount {
    final expenses = List<Expense>.from(state.expenses);
    expenses.sort((a, b) => b.amount.compareTo(a.amount));
    return expenses;
  }
}

final expenseProvider = StateNotifierProvider<ExpenseNotifier, ExpenseState>((ref) {
  return ExpenseNotifier(ref.read(expenseRepositoryProvider));
});
