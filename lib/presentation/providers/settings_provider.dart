import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsState {
  final AppSettings settings;
  final bool isLoading;
  final String? error;

  const SettingsState({
    this.settings = const AppSettings(),
    this.isLoading = false,
    this.error,
  });

  SettingsState copyWith({
    AppSettings? settings,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier(this._repository) : super(const SettingsState()) {
    loadSettings();
  }

  final SettingsRepository _repository;

  Future<void> loadSettings() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getSettings();
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        error: failure.message,
      ),
      (settings) => state = state.copyWith(
        settings: settings,
        isLoading: false,
      ),
    );
  }

  Future<bool> _save(AppSettings settings) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.updateSettings(settings);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(settings: settings, isLoading: false);
        return true;
      },
    );
  }

  Future<bool> updateLanguage(String language) =>
      _save(state.settings.copyWith(language: language));

  Future<bool> updateTheme(String theme) =>
      _save(state.settings.copyWith(theme: theme));

  Future<bool> updateCurrency(String currency) =>
      _save(state.settings.copyWith(currencyFormat: currency));

  Future<bool> toggleAutoBackup(bool enabled) =>
      _save(state.settings.copyWith(autoBackupEnabled: enabled));

  Future<bool> updateAutoBackupInterval(int days) =>
      _save(state.settings.copyWith(autoBackupIntervalDays: days));

  Future<bool> updateLastBackup(String filePath, int timestamp) =>
      _save(state.settings.copyWith(
        lastBackupPath: filePath,
        lastBackupTimestamp: timestamp,
      ));

  String get currentLanguage => state.settings.language;
  String get currentTheme => state.settings.theme;
  String get currentCurrency => state.settings.currencyFormat;
  bool get isAutoBackupEnabled => state.settings.autoBackupEnabled;
  int get autoBackupInterval => state.settings.autoBackupIntervalDays;
  bool get needsBackup => state.settings.needsBackup;
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier(SettingsRepositoryImpl());
});
