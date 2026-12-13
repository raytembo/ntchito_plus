import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/session/session.dart';
import '../invoices/invoice.dart';
import '../invoices/invoices_providers.dart';
import 'payment.dart';
import 'payments_repository.dart';

final paymentsRepositoryProvider = Provider<PaymentsRepository>(
  (ref) => PaymentsRepository(ref.watch(apiClientProvider)),
);

/// The customer chosen in the filter, or null for all customers.
class PaymentCustomerFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? customerId) => state = customerId;
}

final paymentCustomerFilterProvider =
    NotifierProvider<PaymentCustomerFilter, String?>(PaymentCustomerFilter.new);

/// The payments loaded so far, and what the "load more" footer should show.
class PaymentsListState {
  const PaymentsListState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<SalesPayment> items;
  final bool hasMore;
  final bool loadingMore;
  final String? loadMoreError;
}

/// The payment list: first page, customer filter, paging 50 at a time.
/// It starts over when the filter or the organization changes.
class PaymentsListController extends AsyncNotifier<PaymentsListState> {
  @override
  Future<PaymentsListState> build() async {
    final organizationId = ref.watch(
      currentOrganizationProvider.select((o) => o?.id),
    );
    final customerId = ref.watch(paymentCustomerFilterProvider);
    if (organizationId == null) {
      return const PaymentsListState(items: [], hasMore: false);
    }
    final page = await ref
        .read(paymentsRepositoryProvider)
        .list(customerId: customerId);
    return PaymentsListState(
      items: page,
      hasMore: page.length >= PaymentsRepository.pageSize,
    );
  }

  /// Loads the next page. Safe to call on every scroll.
  Future<void> loadMore() async {
    final current = state;
    if (current is! AsyncData<PaymentsListState>) return;
    final data = current.value;
    if (!data.hasMore || data.loadingMore) return;

    final customerId = ref.read(paymentCustomerFilterProvider);
    state = AsyncData(
      PaymentsListState(items: data.items, hasMore: true, loadingMore: true),
    );
    try {
      final page = await ref
          .read(paymentsRepositoryProvider)
          .list(customerId: customerId, offset: data.items.length);
      // The filter changed while this page was loading: the list restarted.
      if (ref.read(paymentCustomerFilterProvider) != customerId) return;

      final known = {for (final p in data.items) p.id};
      state = AsyncData(
        PaymentsListState(
          items: [...data.items, ...page.where((p) => !known.contains(p.id))],
          hasMore: page.length >= PaymentsRepository.pageSize,
        ),
      );
    } on ApiException catch (e) {
      if (ref.read(paymentCustomerFilterProvider) != customerId) return;
      state = AsyncData(
        PaymentsListState(
          items: data.items,
          hasMore: true,
          loadMoreError: e.message,
        ),
      );
    }
  }
}

final paymentsListProvider =
    AsyncNotifierProvider<PaymentsListController, PaymentsListState>(
      PaymentsListController.new,
    );

/// One payment with its allocations, loaded fresh every time its page opens.
final paymentProvider = FutureProvider.autoDispose.family<PaymentDetail, String>(
  (ref, id) => ref.watch(paymentsRepositoryProvider).get(id),
);

/// A customer's invoices that can still take a payment (issued or partially
/// paid). Loaded when the customer is chosen on the payment form.
final payableInvoicesProvider = FutureProvider.autoDispose
    .family<List<Invoice>, String>(
      (ref, customerId) =>
          ref.watch(invoicesRepositoryProvider).payableFor(customerId),
    );
