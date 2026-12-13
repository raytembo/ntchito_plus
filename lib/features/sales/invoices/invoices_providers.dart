import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/session/session.dart';
import 'invoice.dart';
import 'invoices_repository.dart';

final invoicesRepositoryProvider = Provider<InvoicesRepository>(
  (ref) => InvoicesRepository(ref.watch(apiClientProvider)),
);

/// The status chip chosen on the list: draft, issued, partially_paid, paid,
/// void, or null for All.
class InvoiceStatusFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? status) => state = status;
}

final invoiceStatusFilterProvider =
    NotifierProvider<InvoiceStatusFilter, String?>(InvoiceStatusFilter.new);

/// The invoices loaded so far, and what the "load more" footer should show.
class InvoicesListState {
  const InvoicesListState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<Invoice> items;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;
}

/// The invoice list: first page, status filter, paging 50 at a time.
/// It starts over when the filter or the organization changes.
class InvoicesListController extends AsyncNotifier<InvoicesListState> {
  @override
  Future<InvoicesListState> build() async {
    final organizationId = ref.watch(
      currentOrganizationProvider.select((o) => o?.id),
    );
    final status = ref.watch(invoiceStatusFilterProvider);
    if (organizationId == null) {
      return const InvoicesListState(items: [], hasMore: false);
    }
    final page = await ref.read(invoicesRepositoryProvider).list(status: status);
    return InvoicesListState(
      items: page,
      hasMore: page.length >= InvoicesRepository.pageSize,
    );
  }

  /// Loads the next page. Safe to call on every scroll.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AsyncData<InvoicesListState>) return;
    final data = current.value;
    if (!data.hasMore || data.loadingMore) return;

    final status = ref.read(invoiceStatusFilterProvider);
    state = AsyncData(
      InvoicesListState(items: data.items, hasMore: true, loadingMore: true),
    );
    try {
      final page = await ref
          .read(invoicesRepositoryProvider)
          .list(status: status, offset: data.items.length);
      // The filter changed while this page was loading: the list restarted.
      if (ref.read(invoiceStatusFilterProvider) != status) return;

      final known = {for (final i in data.items) i.id};
      state = AsyncData(
        InvoicesListState(
          items: [...data.items, ...page.where((i) => !known.contains(i.id))],
          hasMore: page.length >= InvoicesRepository.pageSize,
        ),
      );
    } on ApiException catch (e) {
      if (ref.read(invoiceStatusFilterProvider) != status) return;
      state = AsyncData(
        InvoicesListState(
          items: data.items,
          hasMore: true,
          loadMoreError: e.message,
        ),
      );
    }
  }
}

final invoicesListProvider =
    AsyncNotifierProvider<InvoicesListController, InvoicesListState>(
      InvoicesListController.new,
    );

/// One invoice with its lines, loaded fresh every time its page opens.
final invoiceProvider = FutureProvider.autoDispose.family<InvoiceDetail, String>(
  (ref, id) => ref.watch(invoicesRepositoryProvider).get(id),
);

/// The latest 5 invoices for the Home screen. Every place that changes an
/// invoice also calls ref.invalidate(recentInvoicesProvider).
final recentInvoicesProvider = FutureProvider<List<Invoice>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(invoicesRepositoryProvider).recent();
});
