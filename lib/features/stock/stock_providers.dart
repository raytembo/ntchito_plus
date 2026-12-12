import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/session/session.dart';
import '../../core/widgets/choice_field.dart';
import '../catalog/products/products_providers.dart';
import 'stock_level.dart';
import 'stock_repository.dart';

final stockRepositoryProvider = Provider<StockRepository>(
  (ref) => StockRepository(ref.watch(apiClientProvider)),
);

/// The warehouse chosen in the filter, or null for all warehouses.
class StockWarehouseFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? warehouseId) => state = warehouseId;
}

final stockWarehouseFilterProvider =
    NotifierProvider<StockWarehouseFilter, String?>(StockWarehouseFilter.new);

/// The stock levels loaded so far, and what the "load more" footer should show.
class StockLevelsState {
  const StockLevelsState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<StockLevel> items;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;
}

/// The stock level list: first page, warehouse filter, paging 50 at a time.
/// It starts over when the filter or the organization changes.
class StockLevelsController extends AsyncNotifier<StockLevelsState> {
  @override
  Future<StockLevelsState> build() async {
    final organizationId = ref.watch(
      currentOrganizationProvider.select((o) => o?.id),
    );
    final warehouseId = ref.watch(stockWarehouseFilterProvider);
    if (organizationId == null) {
      return const StockLevelsState(items: [], hasMore: false);
    }
    final page = await ref
        .read(stockRepositoryProvider)
        .levels(warehouseId: warehouseId);
    return StockLevelsState(
      items: page,
      hasMore: page.length >= StockRepository.pageSize,
    );
  }

  /// Loads the next page. Safe to call on every scroll.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AsyncData<StockLevelsState>) return;
    final data = current.value;
    if (!data.hasMore || data.loadingMore) return;

    final warehouseId = ref.read(stockWarehouseFilterProvider);
    state = AsyncData(
      StockLevelsState(items: data.items, hasMore: true, loadingMore: true),
    );
    try {
      final page = await ref
          .read(stockRepositoryProvider)
          .levels(warehouseId: warehouseId, offset: data.items.length);
      // The filter changed while this page was loading: the list restarted.
      if (ref.read(stockWarehouseFilterProvider) != warehouseId) return;

      // A level is one product in one warehouse.
      final known = {for (final l in data.items) '${l.productId}/${l.warehouseId}'};
      state = AsyncData(
        StockLevelsState(
          items: [
            ...data.items,
            ...page.where((l) => !known.contains('${l.productId}/${l.warehouseId}')),
          ],
          hasMore: page.length >= StockRepository.pageSize,
        ),
      );
    } on ApiException catch (e) {
      if (ref.read(stockWarehouseFilterProvider) != warehouseId) return;
      state = AsyncData(
        StockLevelsState(
          items: data.items,
          hasMore: true,
          loadMoreError: e.message,
        ),
      );
    }
  }
}

final stockLevelsProvider =
    AsyncNotifierProvider<StockLevelsController, StockLevelsState>(
      StockLevelsController.new,
    );

/// product id -> reorder level, for the low-stock highlight. While it loads
/// (or if it fails) rows simply show no highlight.
final reorderLevelsProvider = Provider<Map<String, double>>((ref) {
  final products = ref.watch(allProductsProvider);
  final data = products.asData;
  if (data == null) return const {};
  return {for (final p in data.value) p.id: p.reorderLevel};
});

/// Products that can be adjusted: only those that track stock.
final trackedProductChoicesProvider = Provider<AsyncValue<List<Choice>>>(
  (ref) => ref
      .watch(allProductsProvider)
      .whenData(
        (products) => [
          for (final p in products)
            if (p.trackStock) Choice(p.id, '${p.name} (${p.sku})'),
        ],
      ),
);
