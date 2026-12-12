import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/search_field.dart';
import 'supplier.dart';
import 'suppliers_providers.dart';

/// Supplier list with search, pull-to-refresh and "load more" on scroll.
/// Shown inside the Contacts tab, so it has no app bar of its own.
class SuppliersListPage extends ConsumerStatefulWidget {
  const SuppliersListPage({super.key});

  @override
  ConsumerState<SuppliersListPage> createState() => _SuppliersListPageState();
}

class _SuppliersListPageState extends ConsumerState<SuppliersListPage> {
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
      ref.read(suppliersListProvider.notifier).loadMore();
    }
  }

  static String _subtitle(Supplier c) {
    final phone = c.phone;
    return [
      if (phone != null && phone.isNotEmpty) phone,
      'Terms: ${c.termsLabel}',
      if (!c.isActive) 'Inactive',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(suppliersListProvider);
    final query = ref.watch(supplierSearchProvider);
    final canWrite = ref.watch(canWriteProvider);

    // The empty state has its own "Add" button, so the + button steps aside:
    // a screen gets one orange emphasis.
    final items = list is AsyncData<SuppliersListState>
        ? list.value.items
        : null;
    final showEmptyAction = items != null && items.isEmpty && query.isEmpty;

    return Scaffold(
      floatingActionButton: canWrite && !showEmptyAction
          ? FloatingActionButton(
              tooltip: 'Add supplier',
              onPressed: () => context.push('/contacts/suppliers/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(NtSpace.s4),
            child: SearchField(
              hint: 'Search suppliers',
              onChanged: ref.read(supplierSearchProvider.notifier).set,
            ),
          ),
          Expanded(
            child: AsyncValueView<SuppliersListState>(
              value: list,
              onRetry: () => ref.invalidate(suppliersListProvider),
              isEmpty: (state) => state.items.isEmpty,
              emptyMessage: query.isEmpty
                  ? 'No suppliers yet. Add your first supplier.'
                  : 'No suppliers match your search.',
              emptyActionLabel: canWrite && showEmptyAction
                  ? 'Add supplier'
                  : null,
              onEmptyAction: () => context.push('/contacts/suppliers/new'),
              data: (state) => RefreshIndicator(
                onRefresh: () async {
                  await ref.refresh(suppliersListProvider.future);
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
                            .read(suppliersListProvider.notifier)
                            .loadMore,
                      );
                    }
                    final supplier = state.items[index];
                    return ListTile(
                      title: Text(supplier.name),
                      subtitle: Text(_subtitle(supplier)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push('/contacts/suppliers/${supplier.id}'),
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

  final SuppliersListState state;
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
