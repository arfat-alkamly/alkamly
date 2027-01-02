import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/injection.dart';
import '../../domain/entities/reports.dart';
import '../../domain/repositories/reports_repository.dart';

class ReportState {
  final LedgerReport? ledgerReport;
  final DaybookReport? daybookReport;
  final ProfitLossReport? profitLossReport;
  final BalanceSheetReport? balanceSheetReport;
  final bool isLoading;
  final String? error;
  final String? currentReportType;

  const ReportState({
    this.ledgerReport,
    this.daybookReport,
    this.profitLossReport,
    this.balanceSheetReport,
    this.isLoading = false,
    this.error,
    this.currentReportType,
  });

  ReportState copyWith({
    LedgerReport? ledgerReport,
    DaybookReport? daybookReport,
    ProfitLossReport? profitLossReport,
    BalanceSheetReport? balanceSheetReport,
    bool? isLoading,
    String? error,
    String? currentReportType,
    bool clearError = false,
    bool clearLedger = false,
    bool clearDaybook = false,
    bool clearProfitLoss = false,
    bool clearBalanceSheet = false,
    bool clearType = false,
  }) {
    return ReportState(
      ledgerReport: clearLedger ? null : ledgerReport ?? this.ledgerReport,
      daybookReport: clearDaybook ? null : daybookReport ?? this.daybookReport,
      profitLossReport: clearProfitLoss ? null : profitLossReport ?? this.profitLossReport,
      balanceSheetReport: clearBalanceSheet ? null : balanceSheetReport ?? this.balanceSheetReport,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      currentReportType: clearType ? null : currentReportType ?? this.currentReportType,
    );
  }
}

class ReportNotifier extends StateNotifier<ReportState> {
  ReportNotifier(this._repository) : super(const ReportState());

  final ReportsRepository _repository;

  Future<void> generateLedgerReport({
    required int customerId,
    required int startDate,
    required int endDate,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, currentReportType: 'LEDGER');
    final result = await _repository.generateLedgerReport(
      customerId: customerId,
      startDate: startDate,
      endDate: endDate,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (report) => state = state.copyWith(isLoading: false, ledgerReport: report),
    );
  }

  Future<void> generateDaybookReport({
    required int businessId,
    required int startDate,
    required int endDate,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, currentReportType: 'DAYBOOK');
    // The domain daybook contract is a single business date; use the selected end date.
    final result = await _repository.generateDaybookReport(
      businessId: businessId,
      date: endDate,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (report) => state = state.copyWith(isLoading: false, daybookReport: report),
    );
  }

  Future<void> generateProfitLossReport({
    required int businessId,
    required int startDate,
    required int endDate,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, currentReportType: 'PROFIT_LOSS');
    final result = await _repository.generateProfitLossReport(
      businessId: businessId,
      startDate: startDate,
      endDate: endDate,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (report) => state = state.copyWith(isLoading: false, profitLossReport: report),
    );
  }

  Future<void> generateBalanceSheetReport({
    required int businessId,
    required int asOfDate,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, currentReportType: 'BALANCE_SHEET');
    final result = await _repository.generateBalanceSheet(
      businessId: businessId,
      asOfDate: asOfDate,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (report) => state = state.copyWith(isLoading: false, balanceSheetReport: report),
    );
  }

  void clearAllReports() => state = state.copyWith(
    clearLedger: true,
    clearDaybook: true,
    clearProfitLoss: true,
    clearBalanceSheet: true,
    clearType: true,
  );

  void clearLedgerReport() => state = state.copyWith(clearLedger: true);
  void clearDaybookReport() => state = state.copyWith(clearDaybook: true);
  void clearProfitLossReport() => state = state.copyWith(clearProfitLoss: true);
  void clearBalanceSheetReport() => state = state.copyWith(clearBalanceSheet: true);
  void clearError() => state = state.copyWith(clearError: true);
}

final reportProvider = StateNotifierProvider<ReportNotifier, ReportState>((ref) {
  return ReportNotifier(ref.read(reportsRepositoryProvider));
});
