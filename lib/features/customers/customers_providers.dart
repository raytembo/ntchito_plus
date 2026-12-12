import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/api_providers.dart';
import '../../core/session/session.dart';
import '../../core/widgets/choice_field.dart';
import 'customer.dart';
import 'customers_repository.dart';

final customersRepositoryProvider = Provider<CustomersRepository>(
  (ref) => CustomersRepository(ref.watch(apiClientProvider)),
);

/// The text in the search box (already debounced by SearchField).
class CustomerSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query;
}

final customerSearchProvider = NotifierProvider<CustomerSearch, String>(
  CustomerSearch.new,
);

/// The customers loaded so far, and what the "load more" footer should show.
class CustomersListState {
  const CustomersListState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<Customer> items;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;
}

/// The customer list: first page, search, and paging 50 at a time.
/// It starts over when the search text or the organization changes.
class CustomersListController extends AsyncNotifier<CustomersListState> {
  @override
  Future<CustomersListState> build() async {
    final organizationId = ref.watch(
      currentOrganizationProvider.select((o) => o?.id),
    );
    final query = ref.watch(customerSearchProvider);
    if (organizationId == null) {
      return const CustomersListState(items: [], hasMore: false);
    }
    final page = await ref.read(customersRepositoryProvider).list(q: query);
    return CustomersListState(
      items: page,
      hasMore: page.length >= CustomersRepository.pageSize,
    );
  }

  /// Loads the next page. Safe to call on every scroll: it does nothing while
  /// a page is loading or when everything is loaded.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AsyncData<CustomersListState>) return;
    final data = current.value;
    if (!data.hasMore || data.loadingMore) return;

    final query = ref.read(customerSearchProvider);
    state = AsyncData(
      CustomersListState(items: data.items, hasMore: true, loadingMore: true),
    );
    try {
      final page = await ref
          .read(customersRepositoryProvider)
          .list(q: query, offset: data.items.length);
      // The search changed while this page was loading: the list restarted.
      if (ref.read(customerSearchProvider) != query) return;

      final known = {for (final c in data.items) c.id};
      state = AsyncData(
        CustomersListState(
          items: [...data.items, ...page.where((c) => !known.contains(c.id))],
          hasMore: page.length >= CustomersRepository.pageSize,
        ),
      );
    } on ApiException catch (e) {
      if (ref.read(customerSearchProvider) != query) return;
      state = AsyncData(
        CustomersListState(
          items: data.items,
          hasMore: true,
          loadMoreError: e.message,
        ),
      );
    }
  }
}

final customersListProvider =
    AsyncNotifierProvider<CustomersListController, CustomersListState>(
      CustomersListController.new,
    );

/// One customer, loaded fresh every time its page opens.
final customerProvider = FutureProvider.autoDispose.family<Customer, String>(
  (ref, id) => ref.watch(customersRepositoryProvider).get(id),
);

/// Every customer of the current organization, loaded once and kept, so lists
/// that only have a customer id (invoices, payments) can show the name.
/// Call ref.invalidate(allCustomersProvider) after a customer changes.
final allCustomersProvider = FutureProvider<List<Customer>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(customersRepositoryProvider).all();
});

/// customer id -> name. Empty while the list is loading.
final customerNamesProvider = Provider<Map<String, String>>((ref) {
  final customers = ref.watch(allCustomersProvider);
  if (customers is! AsyncData<List<Customer>>) return const {};
  return {for (final c in customers.value) c.id: c.name};
});

/// The name for [id], or a placeholder while the list loads or if it is unknown.
String customerNameFor(Map<String, String> names, String id) =>
    names[id] ?? (names.isEmpty ? '…' : 'Unknown customer');

/// Active customers as drop-down options (for the invoice form).
final customerChoicesProvider = Provider<AsyncValue<List<Choice>>>(
  (ref) => ref
      .watch(allCustomersProvider)
      .whenData(
        (list) => [
          for (final c in list)
            if (c.isActive) Choice(c.id, c.name),
        ],
      ),
);
