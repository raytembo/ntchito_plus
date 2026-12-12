import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/search_field.dart';
import '../categories/categories_providers.dart';
import 'product.dart';
import 'products_providers.dart';

/// Product list with search (name or SKU), a category filter, pull-to-refresh
/// and "load more" on scroll.
class ProductsListPage extends ConsumerStatefulWidget {
  const ProductsListPage({super.key});

  @override
  ConsumerState<ProductsListPage> createState() => _ProductsListPageState();
}

class _ProductsListPageState extends ConsumerState<ProductsListPage> {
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
      ref.read(productsListProvider.notifier).loadMore();
    }
  }

  static String _subtitle(Product p, String currency) => [
    p.sku,
    Money.format(p.salePrice, currency),
    if (!p.isActive) 'Inactive',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(productsListProvider);
    final query = ref.watch(productSearchProvider);
    final categoryId = ref.watch(productCategoryFilterProvider);
    final canWrite = ref.watch(canWriteProvider);
    final currency =
        ref.watch(currentOrganizationProvider)?.baseCurrency ?? 'MWK';

    // The empty state has its own Add button, so the + button steps aside.
    final items = list is AsyncData<ProductsListState>
        ? list.value.items
        : null;
    final filtering = query.isNotEmpty || categoryId != null;
    final showEmptyAction = items != null && items.isEmpty && !filtering;

    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton: canWrite && !showEmptyAction
          ? FloatingActionButton(
              tooltip: 'Add product',
              onPressed: () => context.push('/more/products/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              NtSpace.s4,
              NtSpace.s4,
              NtSpace.s4,
              NtSpace.s3,
            ),
            child: SearchField(
              hint: 'Search by name or SKU',
              onChanged: ref.read(productSearchProvider.notifier).set,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: NtSpace.s4),
            child: ChoiceField(
              choices: ref.watch(categoryChoicesProvider),
              value: categoryId,
              noneLabel: 'All categories',
              onChanged: ref.read(productCategoryFilterProvider.notifier).set,
              onRetry: () => ref.invalidate(categoriesProvider),
            ),
          ),
          const SizedBox(height: NtSpace.s3),
          Expanded(
            child: AsyncValueView<ProductsListState>(
              value: list,
              onRetry: () => ref.invalidate(productsListProvider),
              isEmpty: (state) => state.items.isEmpty,
              emptyMessage: filtering
                  ? 'No products match your search.'
                  : 'No products yet. Add your first product.',
              emptyActionLabel: canWrite && showEmptyAction
                  ? 'Add product'
                  : null,
              onEmptyAction: () => context.push('/more/products/new'),
              data: (state) => RefreshIndicator(
                onRefresh: () async {
                  await ref.refresh(productsListProvider.future);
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
                            .read(productsListProvider.notifier)
                            .loadMore,
                      );
                    }
                    final product = state.items[index];
                    return ListTile(
                      title: Text(product.name),
                      subtitle: Text(_subtitle(product, currency)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/more/products/${product.id}'),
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

  final ProductsListState state;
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
