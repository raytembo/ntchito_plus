import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/inline_error.dart';
import '../../customers/customers_providers.dart';
import 'payment.dart';
import 'payments_providers.dart';

/// The Payments tab: paged list with a customer filter. Customer names come
/// from the cached customers list.
class PaymentsListPage extends ConsumerStatefulWidget {
  const PaymentsListPage({super.key});

  @override
  ConsumerState<PaymentsListPage> createState() => _PaymentsListPageState();
}

class _PaymentsListPageState extends ConsumerState<PaymentsListPage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 300) {
      ref.read(paymentsListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(paymentsListProvider);
    final customerId = ref.watch(paymentCustomerFilterProvider);
    final canWrite = ref.watch(canWriteProvider);
    final names = ref.watch(customerNamesProvider);

    // The empty state has its own button, so the + button steps aside.
    final items = list is AsyncData<PaymentsListState> ? list.value.items : null;
    final showEmptyAction = items != null && items.isEmpty && customerId == null;

    return Scaffold(
      floatingActionButton: canWrite && !showEmptyAction
          ? FloatingActionButton(
              tooltip: 'Record payment',
              onPressed: () => context.push('/sales/payments/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(NtSpace.s4),
            child: ChoiceField(
              choices: ref.watch(customerChoicesProvider),
              value: customerId,
              noneLabel: 'All customers',
              onChanged: ref.read(paymentCustomerFilterProvider.notifier).set,
              onRetry: () => ref.invalidate(allCustomersProvider),
            ),
          ),
          Expanded(
            child: AsyncValueView<PaymentsListState>(
              value: list,
              onRetry: () => ref.invalidate(paymentsListProvider),
              isEmpty: (state) => state.items.isEmpty,
              emptyMessage: customerId == null
                  ? 'No payments yet. Record your first payment.'
                  : 'No payments from this customer.',
              emptyActionLabel: canWrite && showEmptyAction
                  ? 'Record payment'
                  : null,
              onEmptyAction: () => context.push('/sales/payments/new'),
              data: (state) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(allCustomersProvider); // fresh names
                  await ref.refresh(paymentsListProvider.future);
                },
                child: ListView.separated(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: state.items.length + 1,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    if (index == state.items.length) {
                      return _Footer(
                        state: state,
                        onRetry: ref.read(paymentsListProvider.notifier).loadMore,
                      );
                    }
                    final payment = state.items[index];
                    return _PaymentTile(
                      payment: payment,
                      customerName: customerNameFor(names, payment.customerId),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Number, customer, method and date, the amount, and any unallocated part.
class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment, required this.customerName});

  final SalesPayment payment;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      isThreeLine: payment.unallocated > 0,
      title: Text(payment.number.isEmpty ? 'Payment' : payment.number),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(customerName),
          Text(
            '${paymentMethodLabel(payment.method)} · '
            '${Dates.formatTimestamp(payment.paidAt)}',
          ),
          if (payment.unallocated > 0)
            Text(
              'Unallocated ${Money.format(payment.unallocated, payment.currency)}',
            ),
        ],
      ),
      trailing: Text(
        Money.format(payment.amount, payment.currency),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      onTap: () => context.push('/sales/payments/${payment.id}'),
    );
  }
}

/// Spinner or error under the last row while the next page loads.
class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final PaymentsListState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(NtSpace.s4),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = state.loadMoreError;
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(NtSpace.s4),
        child: InlineError(message: error, onRetry: onRetry),
      );
    }
    return const SizedBox.shrink();
  }
}
