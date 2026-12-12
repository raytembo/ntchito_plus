import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/status_badge.dart';
import '../../customers/customers_providers.dart';
import 'invoice.dart';
import 'invoices_providers.dart';

/// Status chips: label and the API value (null means All).
const _filters = <(String, String?)>[
  ('All', null),
  ('Draft', 'draft'),
  ('Issued', 'issued'),
  ('Partially paid', 'partially_paid'),
  ('Paid', 'paid'),
  ('Void', 'void'),
];

/// The Sales tab: invoices with a status filter, pull-to-refresh and
/// "load more" on scroll. Customer names come from the cached customers list.
class InvoicesListPage extends ConsumerStatefulWidget {
  const InvoicesListPage({super.key});

  @override
  ConsumerState<InvoicesListPage> createState() => _InvoicesListPageState();
}

class _InvoicesListPageState extends ConsumerState<InvoicesListPage> {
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
      ref.read(invoicesListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(invoicesListProvider);
    final status = ref.watch(invoiceStatusFilterProvider);
    final canWrite = ref.watch(canWriteProvider);
    final names = ref.watch(customerNamesProvider);
    final scheme = Theme.of(context).colorScheme;

    // The empty state has its own button, so the + button steps aside.
    final items = list is AsyncData<InvoicesListState> ? list.value.items : null;
    final showEmptyAction = items != null && items.isEmpty && status == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Sales')),
      floatingActionButton: canWrite && !showEmptyAction
          ? FloatingActionButton(
              tooltip: 'New invoice',
              onPressed: () => context.push('/sales/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: NtSpace.s4,
              vertical: NtSpace.s3,
            ),
            child: Row(
              children: [
                for (final (label, value) in _filters) ...[
                  ChoiceChip(
                    label: Text(label),
                    selected: status == value,
                    // Selected = ink fill plus a check mark, not orange.
                    selectedColor: scheme.onSurface,
                    checkmarkColor: scheme.surface,
                    labelStyle: TextStyle(
                      color: status == value ? scheme.surface : scheme.onSurface,
                    ),
                    onSelected: (_) => ref
                        .read(invoiceStatusFilterProvider.notifier)
                        .set(value),
                  ),
                  const SizedBox(width: NtSpace.s2),
                ],
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView<InvoicesListState>(
              value: list,
              onRetry: () => ref.invalidate(invoicesListProvider),
              isEmpty: (state) => state.items.isEmpty,
              emptyMessage: status == null
                  ? 'No invoices yet. Create your first invoice.'
                  : 'No invoices with this status.',
              emptyActionLabel: canWrite && showEmptyAction
                  ? 'Create invoice'
                  : null,
              onEmptyAction: () => context.push('/sales/new'),
              data: (state) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(allCustomersProvider); // fresh names
                  await ref.refresh(invoicesListProvider.future);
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
                        onRetry: ref.read(invoicesListProvider.notifier).loadMore,
                      );
                    }
                    final invoice = state.items[index];
                    return _InvoiceTile(
                      invoice: invoice,
                      customerName: customerNameFor(names, invoice.customerId),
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

/// Number (or "Draft"), customer name, due date, total and balance due, and
/// the status badge. The badge is colour plus a word, never colour alone.
class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.invoice, required this.customerName});

  final Invoice invoice;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    final due = invoice.dueDate;
    return ListTile(
      isThreeLine: true,
      title: Text(invoice.number ?? 'Draft'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(customerName),
          if (due != null && due.isNotEmpty) Text('Due ${Dates.formatDate(due)}'),
          Text(
            'Total ${Money.format(invoice.total, invoice.currency)}'
            ' · Balance ${Money.format(invoice.balanceDue, invoice.currency)}',
          ),
        ],
      ),
      trailing: StatusBadge(status: invoice.status),
      onTap: () => context.push('/sales/${invoice.id}'),
    );
  }
}

/// Spinner or error under the last row while the next page loads.
class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final InvoicesListState state;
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
