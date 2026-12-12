import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/session/session.dart';
import 'product.dart';
import 'products_repository.dart';

final productsRepositoryProvider = Provider<ProductsRepository>(
  (ref) => ProductsRepository(ref.watch(apiClientProvider)),
);

/// The text in the search box (already debounced by SearchField).
class ProductSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

final productSearchProvider = NotifierProvider<ProductSearch, String>(
  ProductSearch.new,
);

/// The category chosen in the filter, or null for all categories.
class ProductCategoryFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? categoryId) => state = categoryId;
}

final productCategoryFilterProvider =
    NotifierProvider<ProductCategoryFilter, String?>(ProductCategoryFilter.new);

/// The products loaded so far, and what the "load more" footer should show.
class ProductsListState {
  const ProductsListState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<Product> items;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;
}

/// The product list: first page, search, category filter, and paging 50 at a time.
/// It starts over when the search, the filter or the organization changes.
class ProductsListController extends AsyncNotifier<ProductsListState> {
  @override
  Future<ProductsListState> build() async {
    final organizationId = ref.watch(
      currentOrganizationProvider.select((o) => o?.id),
    );
    final query = ref.watch(productSearchProvider);
    final categoryId = ref.watch(productCategoryFilterProvider);
    if (organizationId == null) {
      return const ProductsListState(items: [], hasMore: false);
    }
    final page = await ref
        .read(productsRepositoryProvider)
        .list(q: query, categoryId: categoryId);
    return ProductsListState(
      items: page,
      hasMore: page.length >= ProductsRepository.pageSize,
    );
  }

  /// Loads the next page. Safe to call on every scroll: it does nothing while
  /// a page is loading or when everything is loaded.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AsyncData<ProductsListState>) return;
    final data = current.value;
    if (!data.hasMore || data.loadingMore) return;

    final query = ref.read(productSearchProvider);
    final categoryId = ref.read(productCategoryFilterProvider);
    bool changed() =>
        ref.read(productSearchProvider) != query ||
        ref.read(productCategoryFilterProvider) != categoryId;

    state = AsyncData(
      ProductsListState(items: data.items, hasMore: true, loadingMore: true),
    );
    try {
      final page = await ref
          .read(productsRepositoryProvider)
          .list(q: query, categoryId: categoryId, offset: data.items.length);
      // The search or filter changed while this page was loading: it restarted.
      if (changed()) return;

      final known = {for (final p in data.items) p.id};
      state = AsyncData(
        ProductsListState(
          items: [...data.items, ...page.where((p) => !known.contains(p.id))],
          hasMore: page.length >= ProductsRepository.pageSize,
        ),
      );
    } on ApiException catch (e) {
      if (changed()) return;
      state = AsyncData(
        ProductsListState(
          items: data.items,
          hasMore: true,
          loadMoreError: e.message,
        ),
      );
    }
  }
}

final productsListProvider =
    AsyncNotifierProvider<ProductsListController, ProductsListState>(
      ProductsListController.new,
    );

/// One product, loaded fresh every time its page opens.
final productProvider = FutureProvider.autoDispose.family<Product, String>(
  (ref, id) => ref.watch(productsRepositoryProvider).get(id),
);

/// Every product of the current organization, for lookups (reorder levels, the
/// Adjust stock picker). Call ref.invalidate(allProductsProvider) after a
/// product is created, edited or deleted.
final allProductsProvider = FutureProvider<List<Product>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(productsRepositoryProvider).all();
});
