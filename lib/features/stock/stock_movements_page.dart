import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/form_utils.dart';
import '../../core/format.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/inline_error.dart';
import 'stock_level.dart';
import 'stock_movement.dart';
import 'stock_providers.dart';
import 'stock_repository.dart';
import '../../core/theme/colors.dart';

/// The movements of one product in one warehouse, newest first, paged.
/// [level] only supplies the title; the ids come from the route.
class StockMovementsPage extends ConsumerStatefulWidget {
  const StockMovementsPage({
    super.key,
    required this.productId,
    required this.warehouseId,
    this.level,
  });

  final String productId;
  final String warehouseId;
  final StockLevel? level;

  @override
  ConsumerState<StockMovementsPage> createState() => _StockMovementsPageState();
}

class _StockMovementsPageState extends ConsumerState<StockMovementsPage> {
  final _scroll = ScrollController();
  final _items = <StockMovement>[];
  bool _loading = true; // first page
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error; // first page failed
  String? _moreError; // a later page failed

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 300) _loadMore();
  }

  Future<List<StockMovement>> _fetch(int offset) =>
      ref.read(stockRepositoryProvider).movements(
        productId: widget.productId,
        warehouseId: widget.warehouseId,
        offset: offset,
      );

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _fetch(0);
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page);
        _hasMore = page.length >= StockRepository.pageSize;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final page = await _fetch(_items.length);
      if (!mounted) return;
      final known = {for (final m in _items) m.id};
      setState(() {
        _items.addAll(page.where((m) => !known.contains(m.id)));
        _hasMore = page.length >= StockRepository.pageSize;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _moreError = e.message;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.level;
    final currency = ref.watch(currentOrganizationProvider)?.baseCurrency ?? 'MWK';

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = ErrorView(message: _error!, onRetry: _loadFirst);
    } else if (_items.isEmpty) {
      body = const EmptyState(message: 'No movements yet.');
    } else {
      body = RefreshIndicator(
        onRefresh: _loadFirst,
        child: ListView.separated(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _items.length + 1,
          separatorBuilder: (context, index) => const Divider(),
          itemBuilder: (context, index) {
            if (index == _items.length) {
              if (_loadingMore) {
                return const Padding(
                  padding: EdgeInsets.all(NtSpace.s4),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (_moreError != null) {
                return Padding(
                  padding: const EdgeInsets.all(NtSpace.s4),
                  child: InlineError(message: _moreError!, onRetry: _loadMore),
                );
              }
              return const SizedBox.shrink();
            }
            return _MovementTile(movement: _items[index], currency: currency);
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(level?.productName ?? 'Movements')),
      body: Column(
        children: [
          if (level != null)
            Padding(
              padding: const EdgeInsets.all(NtSpace.s4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${level.sku} · ${level.warehouseCode}',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: mutedOf(context),
                  ),
                ),
              ),
            ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// Date, type, signed quantity (sage "+" for in, rose "-" for out), unit cost, note.
class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement, required this.currency});

  final StockMovement movement;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isIn = movement.isIn;
    // The sign is part of the text, so colour is never the only cue.
    final signed = isIn
        ? '+${numberText(movement.quantity)}'
        : '-${numberText(movement.quantity.abs())}';
    final note = movement.note;
    return ListTile(
      title: Row(
        children: [
          Text(
            signed,
            style: text.titleLarge?.copyWith(
              color: isIn ? NtColors.modSage : NtColors.modRose,
            ),
          ),
          const SizedBox(width: NtSpace.s3),
          Expanded(child: Text(movement.typeLabel)),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Dates.formatTimestamp(movement.createdAt)),
          Text('Unit cost ${Money.format(movement.unitCost, currency)}'),
          if (note != null && note.isNotEmpty) Text(note),
        ],
      ),
    );
  }
}
