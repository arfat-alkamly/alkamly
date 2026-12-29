import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/business.dart';

class BusinessState {
  final List<Business> businesses;
  final Business? currentBusiness;
  final bool isLoading;
  final String? error;

  const BusinessState({
    this.businesses = const [],
    this.currentBusiness,
    this.isLoading = false,
    this.error,
  });

  BusinessState copyWith({
    List<Business>? businesses,
    Business? currentBusiness,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return BusinessState(
      businesses: businesses ?? this.businesses,
      currentBusiness: currentBusiness ?? this.currentBusiness,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class BusinessNotifier extends StateNotifier<BusinessState> {
  BusinessNotifier(this._repository) : super(const BusinessState());

  final SettingsRepositoryImpl _repository;

  Future<void> loadBusinesses() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getBusinessProfile(1);
    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        error: failure.message,
      ),
      (profile) {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final business = Business(
          id: 1,
          name: (profile['name'] as String?)?.trim().isNotEmpty == true
              ? profile['name'] as String
              : 'تموينات الكاملي',
          address: profile['address'] as String?,
          phone: profile['phone'] as String?,
          email: profile['email'] as String?,
          gstNumber: profile['gst'] as String?,
          logoPath: profile['logo'] as String?,
          createdAt: now,
          updatedAt: now,
        );
        state = state.copyWith(
          businesses: [business],
          currentBusiness: business,
          isLoading: false,
        );
      },
    );
  }

  Future<void> loadAllBusinesses() => loadBusinesses();

  Future<void> loadBusinessById(int businessId) => loadBusinesses();

  Future<bool> addBusiness(Business business) => updateBusiness(business);

  Future<bool> updateBusiness(Business business) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.updateBusinessProfile(1, {
      'name': business.name,
      'address': business.address ?? '',
      'phone': business.phone ?? '',
      'email': business.email ?? '',
      'gst': business.gstNumber ?? '',
      'logo': business.logoPath ?? '',
    });
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(
          businesses: [business],
          currentBusiness: business,
          isLoading: false,
        );
        return true;
      },
    );
  }

  void setCurrentBusiness(Business business) {
    state = state.copyWith(currentBusiness: business);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  int? get currentBusinessId => state.currentBusiness?.id ?? 1;
}

final businessProvider =
    StateNotifierProvider<BusinessNotifier, BusinessState>((ref) {
  return BusinessNotifier(SettingsRepositoryImpl());
});
