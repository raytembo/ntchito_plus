import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/form_utils.dart';
import '../../core/format.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/choice_field.dart';
import '../../core/widgets/inline_error.dart';
import '../catalog/products/products_providers.dart';
import '../catalog/warehouses/warehouses_providers.dart';
import 'stock_level.dart';
import 'stock_providers.dart';

/// The Stock tab: how much of each product is in each warehouse.
/// Filter by warehouse, pull to refresh, tap a row to see its movements.
class StockLevelsPage extends ConsumerStatefulWidget {
  const StockLevelsPage({super.key});

  @override
  ConsumerState<StockLevelsPage> createState() => _StockLevelsPageState();
}

class _StockLevelsPageState extends ConsumerState<StockLevelsPage> {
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
      ref.read(stockLevelsProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(stockLevelsProvider);
    final warehouseId = ref.watch(stockWarehouseFilterProvider);
    final canWrite = ref.watch(canWriteProvider);
    final currency = ref.watch(currentOrganizationProvider)?.baseCurrency ?? 'MWK';
    final reorderLevels = ref.watch(reorderLevelsProvider);

    // The empty state has its own button, so the Adjust stock button steps aside.
    final items = list is AsyncData<StockLevelsState> ? list.value.items : null;
    final showEmptyAction = items != null && items.isEmpty && warehouseId == null;

    return Scaffold(
      appBar: AppBar(title: const Text('Stock')),
      floatingActionButton: canWrite && !showEmptyAction
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/stock/adjust'),
              icon: const Icon(Icons.tune),
              label: const Text('Adjust stock'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(NtSpace.s4),
            child: ChoiceField(
              choices: ref.watch(warehouseChoicesProvider),
              value: warehouseId,
              noneLabel: 'All warehouses',
              onChanged: ref.read(stockWarehouseFilterProvider.notifier).set,
              onRetry: () => ref.invalidate(warehousesProvider),
            ),
          ),
          Expanded(
            child: AsyncValueView<StockLevelsState>(
              value: list,
              onRetry: () => ref.invalidate(stockLevelsProvider),
              isEmpty: (state) => state.items.isEmpty,
              emptyMessage: warehouseId == null
                  ? 'No stock yet. Adjust stock to add your first units.'
                  : 'No stock in this warehouse.',
              emptyActionLabel: canWrite && showEmptyAction
                  ? 'Adjust stock'
                  : null,
              onEmptyAction: () => context.push('/stock/adjust'),
              data: (state) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(allProductsProvider); // fresh reorder levels
                  await ref.refresh(stockLevelsProvider.future);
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
                        onRetry: ref.read(stockLevelsProvider.notifier).loadMore,
                      );
                    }
                    final level = state.items[index];
                    return _LevelTile(
                      level: level,
                      currency: currency,
                      reorderLevel: reorderLevels[level.productId],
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

/// One product in one warehouse. Below the reorder level the row gets a tint
/// AND a "Low stock" line, so it never relies on colour alone.
class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.level,
    required this.currency,
    required this.reorderLevel,
  });

  final StockLevel level;
  final String currency;
  final double? reorderLevel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reorder = reorderLevel;
    final isLow = reorder != null && level.quantity < reorder;
    return ListTile(
      tileColor: isLow ? NtColors.modClay.withValues(alpha: 0.18) : null,
      title: Text(level.productName),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${level.sku} · ${level.warehouseCode}'),
          Text('Average cost ${Money.format(level.avgCost, currency)}'),
          if (isLow)
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, size: NtSpace.s4),
                const SizedBox(width: NtSpace.s1),
                Text('Low stock (reorder at ${numberText(reorder)})'),
              ],
            ),
        ],
      ),
      trailing: Text(
        numberText(level.quantity),
        style: text.titleLarge,
      ),
      onTap: () => context.push(
        '/stock/movements/${level.productId}/${level.warehouseId}',
        extra: level,
      ),
    );
  }
}

/// Spinner or error under the last row while the next page loads.
class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final StockLevelsState state;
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
