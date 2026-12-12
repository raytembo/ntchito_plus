import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/search_field.dart';
import 'customer.dart';
import 'customers_providers.dart';

/// Customer list with search, pull-to-refresh and "load more" on scroll.
/// Shown inside the Contacts tab, so it has no app bar of its own.
class CustomersListPage extends ConsumerStatefulWidget {
  const CustomersListPage({super.key});

  @override
  ConsumerState<CustomersListPage> createState() => _CustomersListPageState();
}

class _CustomersListPageState extends ConsumerState<CustomersListPage> {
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
      ref.read(customersListProvider.notifier).loadMore();
    }
  }

  static String _subtitle(Customer c) {
    final phone = c.phone;
    return [
      if (phone != null && phone.isNotEmpty) phone,
      'Terms: ${c.termsLabel}',
      if (!c.isActive) 'Inactive',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(customersListProvider);
    final query = ref.watch(customerSearchProvider);
    final canWrite = ref.watch(canWriteProvider);

    // The empty state has its own "Add" button, so the + button steps aside:
    // a screen gets one orange emphasis.
    final items = list is AsyncData<CustomersListState>
        ? list.value.items
        : null;
    final showEmptyAction = items != null && items.isEmpty && query.isEmpty;

    return Scaffold(
      floatingActionButton: canWrite && !showEmptyAction
          ? FloatingActionButton(
              tooltip: 'Add customer',
              onPressed: () => context.push('/contacts/customers/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(NtSpace.s4),
            child: SearchField(
              hint: 'Search customers',
              onChanged: ref.read(customerSearchProvider.notifier).set,
            ),
          ),
          Expanded(
            child: AsyncValueView<CustomersListState>(
              value: list,
              onRetry: () => ref.invalidate(customersListProvider),
              isEmpty: (state) => state.items.isEmpty,
              emptyMessage: query.isEmpty
                  ? 'No customers yet. Add your first customer.'
                  : 'No customers match your search.',
              emptyActionLabel: canWrite && showEmptyAction
                  ? 'Add customer'
                  : null,
              onEmptyAction: () => context.push('/contacts/customers/new'),
              data: (state) => RefreshIndicator(
                onRefresh: () async {
                  await ref.refresh(customersListProvider.future);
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
                        onRetry: ref
                            .read(customersListProvider.notifier)
                            .loadMore,
                      );
                    }
                    final customer = state.items[index];
                    return ListTile(
                      title: Text(customer.name),
                      subtitle: Text(_subtitle(customer)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push('/contacts/customers/${customer.id}'),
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

/// Spinner or error under the last row while the next page loads.
class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final CustomersListState state;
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
