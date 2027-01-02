import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/injection.dart';
import '../../domain/entities/item.dart';
import '../../domain/repositories/item_repository.dart';

class ItemState {
  final List<Item> items;
  final Item? selectedItem;
  final bool isLoading;
  final String? error;
  final String searchQuery;

  const ItemState({
    this.items = const [],
    this.selectedItem,
    this.isLoading = false,
    this.error,
    this.searchQuery = '',
  });

  ItemState copyWith({
    List<Item>? items,
    Item? selectedItem,
    bool? isLoading,
    String? error,
    String? searchQuery,
    bool clearError = false,
    bool clearSelected = false,
  }) {
    return ItemState(
      items: items ?? this.items,
      selectedItem: clearSelected ? null : (selectedItem ?? this.selectedItem),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class ItemNotifier extends StateNotifier<ItemState> {
  ItemNotifier(this._repository) : super(const ItemState());

  final ItemRepository _repository;

  Future<void> loadAllItems({int? businessId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getItems(businessId ?? 1);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (items) => state = state.copyWith(isLoading: false, items: items),
    );
  }

  Future<void> loadItemById(int itemId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.getItemById(itemId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (item) => state = state.copyWith(isLoading: false, selectedItem: item),
    );
  }

  Future<void> searchItems(String query, {int? businessId}) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(searchQuery: '');
      await loadAllItems(businessId: businessId);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true, searchQuery: query);
    final result = await _repository.searchItems(
      businessId: businessId ?? 1,
      query: query,
    );
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, error: failure.message),
      (items) => state = state.copyWith(isLoading: false, items: items),
    );
  }

  Future<bool> addItem(Item item) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.addItem(item);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllItems(businessId: item.businessId);
        return true;
      },
    );
  }

  Future<bool> updateItem(Item item) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.updateItem(item);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllItems(businessId: item.businessId);
        return true;
      },
    );
  }

  Future<bool> deleteItem(int itemId, int businessId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repository.deleteItem(itemId);
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, error: failure.message);
        return false;
      },
      (_) {
        loadAllItems(businessId: businessId);
        return true;
      },
    );
  }

  void clearError() => state = state.copyWith(clearError: true);
  void clearSelectedItem() => state = state.copyWith(clearSelected: true);

  void clearSearch({int? businessId}) {
    state = state.copyWith(searchQuery: '');
    loadAllItems(businessId: businessId);
  }

  List<Item> getItemsByType(String itemType) =>
      state.items.where((item) => item.category == itemType).toList();

  List<Item> get productItems => getItemsByType('PRODUCT');
  List<Item> get serviceItems => getItemsByType('SERVICE');
  List<Item> get activeItems => state.items.where((item) => item.isActive).toList();

  List<Item> get itemsSortedByName {
    final items = List<Item>.from(state.items);
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }

  List<Item> get itemsSortedByPrice {
    final items = List<Item>.from(state.items);
    items.sort((a, b) => a.salePrice.compareTo(b.salePrice));
    return items;
  }
}

final itemProvider = StateNotifierProvider<ItemNotifier, ItemState>((ref) {
  return ItemNotifier(ref.read(itemRepositoryProvider));
});
