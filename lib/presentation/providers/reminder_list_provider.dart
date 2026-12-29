import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/local/database/dao/reminder_dao.dart';
import '../../data/models/reminder_model.dart';
import '../../domain/entities/reminder.dart';

class ReminderListState {
  final List<Reminder> reminders;
  final bool isLoading;
  final String? error;

  const ReminderListState({
    this.reminders = const [],
    this.isLoading = false,
    this.error,
  });

  List<Reminder> get overdueReminders {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return reminders.where((r) => r.isOverdue(now)).toList()
      ..sort((a, b) => a.reminderDate.compareTo(b.reminderDate));
  }

  List<Reminder> get upcomingReminders {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return reminders.where((r) => r.isPending && r.reminderDate >= now).toList()
      ..sort((a, b) => a.reminderDate.compareTo(b.reminderDate));
  }

  List<Reminder> get sentReminders {
    return reminders.where((r) => r.isSent).toList()
      ..sort((a, b) => b.reminderDate.compareTo(a.reminderDate));
  }

  ReminderListState copyWith({
    List<Reminder>? reminders,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return ReminderListState(
      reminders: reminders ?? this.reminders,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ReminderListNotifier extends StateNotifier<ReminderListState> {
  final ReminderDao _dao;

  ReminderListNotifier(this._dao) : super(const ReminderListState());

  Future<void> loadReminders(int businessId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final rows = await _dao.getAllReminders(businessId: businessId);
      state = state.copyWith(
        reminders: rows.map((m) => m.toEntity()).toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<Reminder?> addReminder(Reminder reminder) async {
    try {
      final id = await _dao.insert(ReminderModel.fromEntity(reminder));
      final saved = reminder.copyWith(id: id);
      await loadReminders(reminder.businessId);
      return saved;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return null;
    }
  }

  Future<bool> markSent(Reminder reminder) async {
    if (reminder.id == null) return false;
    try {
      await _dao.markAsSent(reminder.id!);
      await loadReminders(reminder.businessId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteReminder(Reminder reminder) async {
    if (reminder.id == null) return false;
    try {
      await _dao.delete(reminder.id!);
      await loadReminders(reminder.businessId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}

final reminderDaoProvider = Provider<ReminderDao>((ref) => ReminderDao());

final reminderListProvider =
    StateNotifierProvider<ReminderListNotifier, ReminderListState>((ref) {
  return ReminderListNotifier(ref.read(reminderDaoProvider));
});
