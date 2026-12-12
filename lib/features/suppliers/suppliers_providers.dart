import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/session/session.dart';
import 'supplier.dart';
import 'suppliers_repository.dart';

final suppliersRepositoryProvider = Provider<SuppliersRepository>(
  (ref) => SuppliersRepository(ref.watch(apiClientProvider)),
);

/// The text in the search box (already debounced by SearchField).
class SupplierSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

final supplierSearchProvider = NotifierProvider<SupplierSearch, String>(
  SupplierSearch.new,
);

/// The suppliers loaded so far, and what the "load more" footer should show.
class SuppliersListState {
  const SuppliersListState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<Supplier> items;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;
}

/// The supplier list: first page, search, and paging 50 at a time.
/// It starts over when the search text or the organization changes.
class SuppliersListController extends AsyncNotifier<SuppliersListState> {
  @override
  Future<SuppliersListState> build() async {
    final organizationId = ref.watch(
      currentOrganizationProvider.select((o) => o?.id),
    );
    final query = ref.watch(supplierSearchProvider);
    if (organizationId == null) {
      return const SuppliersListState(items: [], hasMore: false);
    }
    final page = await ref.read(suppliersRepositoryProvider).list(q: query);
    return SuppliersListState(
      items: page,
      hasMore: page.length >= SuppliersRepository.pageSize,
    );
  }

  /// Loads the next page. Safe to call on every scroll: it does nothing while
  /// a page is loading or when everything is loaded.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AsyncData<SuppliersListState>) return;
    final data = current.value;
    if (!data.hasMore || data.loadingMore) return;

    final query = ref.read(supplierSearchProvider);
    state = AsyncData(
      SuppliersListState(items: data.items, hasMore: true, loadingMore: true),
    );
    try {
      final page = await ref
          .read(suppliersRepositoryProvider)
          .list(q: query, offset: data.items.length);
      // The search changed while this page was loading: the list restarted.
      if (ref.read(supplierSearchProvider) != query) return;

      final known = {for (final c in data.items) c.id};
      state = AsyncData(
        SuppliersListState(
          items: [...data.items, ...page.where((c) => !known.contains(c.id))],
          hasMore: page.length >= SuppliersRepository.pageSize,
        ),
      );
    } on ApiException catch (e) {
      if (ref.read(supplierSearchProvider) != query) return;
      state = AsyncData(
        SuppliersListState(
          items: data.items,
          hasMore: true,
          loadMoreError: e.message,
        ),
      );
    }
  }
}

final suppliersListProvider =
    AsyncNotifierProvider<SuppliersListController, SuppliersListState>(
      SuppliersListController.new,
    );

/// One supplier, loaded fresh every time its page opens.
final supplierProvider = FutureProvider.autoDispose.family<Supplier, String>(
  (ref, id) => ref.watch(suppliersRepositoryProvider).get(id),
);
