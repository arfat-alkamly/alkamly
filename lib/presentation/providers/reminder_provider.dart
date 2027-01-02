import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/injection.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/repositories/reminder_repository.dart';

class ReminderState {
  final List<Reminder> reminders;
  final Reminder? selectedReminder;
  final bool isLoading;
  final String? error;

  const ReminderState({
    this.reminders = const [],
    this.selectedReminder,
    this.isLoading = false,
    this.error,
  });

  ReminderState copyWith({
    List<Reminder>? reminders,
    Reminder? selectedReminder,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool clearSelected = false,
  }) {
    return ReminderState(
      reminders: reminders ?? this.reminders,
      selectedReminder: clearSelected ? null : (selectedReminder ?? this.selectedReminder),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class ReminderNotifier extends StateNotifier<ReminderState> {
  ReminderNotifier(this._repository) : super(const ReminderState());

  final ReminderRepository _repository;

  Future<void> loadAllReminders({int? businessId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getReminders(businessId ?? 1);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (reminders) => state = state.copyWith(isLoading: false, reminders: reminders),
    );
  }

  Future<void> loadReminderById(int reminderId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getReminderById(reminderId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (reminder) => state = state.copyWith(isLoading: false, selectedReminder: reminder),
    );
  }

  Future<void> loadCustomerReminders(int customerId, {int businessId = 1}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getRemindersByCustomer(
      businessId: businessId,
      customerId: customerId,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (reminders) => state = state.copyWith(isLoading: false, reminders: reminders),
    );
  }

  Future<void> loadPendingReminders({int? businessId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getPendingReminders(businessId ?? 1);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (reminders) => state = state.copyWith(isLoading: false, reminders: reminders),
    );
  }

  Future<bool> addReminder(Reminder reminder) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.createReminder(reminder);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllReminders(businessId: reminder.businessId);
        return true;
      },
    );
  }

  Future<bool> updateReminder(Reminder reminder) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.updateReminder(reminder);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllReminders(businessId: reminder.businessId);
        return true;
      },
    );
  }

  Future<bool> deleteReminder(int reminderId, int businessId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.deleteReminder(reminderId);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllReminders(businessId: businessId);
        return true;
      },
    );
  }

  Future<bool> markReminderSent(int reminderId, int businessId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.markAsSent(reminderId);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllReminders(businessId: businessId);
        return true;
      },
    );
  }

  void clearError() => state = state.copyWith(clearError: true);
  void clearSelectedReminder() => state = state.copyWith(clearSelected: true);

  List<Reminder> get pendingReminders =>
      state.reminders.where((reminder) => reminder.isPending).toList();

  List<Reminder> get sentReminders =>
      state.reminders.where((reminder) => reminder.isSent).toList();

  List<Reminder> getRemindersByType(String reminderType) =>
      state.reminders.where((reminder) => reminder.title == reminderType).toList();

  List<Reminder> get paymentReminders => getRemindersByType('PAYMENT');
  List<Reminder> get followUpReminders => getRemindersByType('FOLLOW_UP');
  List<Reminder> get customReminders => getRemindersByType('CUSTOM');

  List<Reminder> get upcomingReminders {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return pendingReminders.where((reminder) => reminder.reminderDate > now).toList();
  }

  List<Reminder> get overdueReminders {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return pendingReminders.where((reminder) => reminder.reminderDate <= now).toList();
  }

  List<Reminder> get remindersSortedByDate {
    final reminders = List<Reminder>.from(state.reminders);
    reminders.sort((a, b) => a.reminderDate.compareTo(b.reminderDate));
    return reminders;
  }
}

final reminderProvider = StateNotifierProvider<ReminderNotifier, ReminderState>((ref) {
  return ReminderNotifier(ref.read(reminderRepositoryProvider));
});
