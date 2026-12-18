import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/form_utils.dart';
import '../../../core/format.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/delete_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../categories/categories_providers.dart';
import '../tax_rates/tax_rates_providers.dart';
import 'product.dart';
import 'products_providers.dart';
import '../../../core/theme/colors.dart';

/// All fields of one product. Category and tax rate show their names, looked
/// up from the lists the app already loads, because the API sends ids only.
class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  bool _deleting = false;

  Future<void> _delete(Product product) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete product?',
      message: '${product.name} will be removed. This cannot be undone.',
      confirmLabel: 'Delete product',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(productsRepositoryProvider).delete(widget.id);
      ref.invalidate(productsListProvider);
      ref.invalidate(allProductsProvider);
      if (mounted) context.pop();
      return;
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
    if (mounted) setState(() => _deleting = false);
  }

  /// The label for [id] from a loaded list, or a short placeholder.
  static String _nameFor(AsyncValue<List<Choice>> choices, String? id) {
    if (id == null) return '—';
    return choices.when(
      data: (list) =>
          list.where((c) => c.id == id).firstOrNull?.label ?? 'Unknown',
      loading: () => 'Loading…',
      error: (error, _) => 'Unavailable',
    );
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = ref.watch(canWriteProvider);
    final currency = ref.watch(currentOrganizationProvider)?.baseCurrency ?? 'MWK';
    final categories = ref.watch(categoryChoicesProvider);
    final taxRates = ref.watch(taxRateChoicesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Product')),
      body: AsyncValueView<Product>(
        value: ref.watch(productProvider(widget.id)),
        onRetry: () => ref.invalidate(productProvider(widget.id)),
        data: (product) => ListView(
          padding: const EdgeInsets.all(NtSpace.s4),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NtSpace.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: NtSpace.s4),
                    _Row('SKU', product.sku),
                    _Row('Barcode', product.barcode),
                    _Row('Category', _nameFor(categories, product.categoryId)),
                    _Row('Tax rate', _nameFor(taxRates, product.taxRateId)),
                    _Row('Unit', product.unit),
                    _Row('Cost price', Money.format(product.costPrice, currency)),
                    _Row('Sale price', Money.format(product.salePrice, currency)),
                    _Row('Track stock', product.trackStock ? 'Yes' : 'No'),
                    _Row('Reorder level', numberText(product.reorderLevel)),
                    _Row('Description', product.description),
                    _Row('Status', product.isActive ? 'Active' : 'Inactive'),
                    _Row('Added', Dates.formatTimestamp(product.createdAt)),
                    _Row(
                      'Last changed',
                      Dates.formatTimestamp(product.updatedAt),
                    ),
                  ],
                ),
              ),
            ),
            if (canWrite) ...[
              const SizedBox(height: NtSpace.s4),
              PrimaryButton(
                label: 'Edit product',
                onPressed: _deleting
                    ? null
                    : () => context.push('/more/products/${product.id}/edit'),
              ),
              const SizedBox(height: NtSpace.s3),
              DeleteButton(
                label: 'Delete product',
                busy: _deleting,
                onPressed: () => _delete(product),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A label with its value. Missing values show a dash.
class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = (value == null || value!.isEmpty) ? '—' : value!;
    return Padding(
      padding: const EdgeInsets.only(bottom: NtSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodyMedium?.copyWith(color: mutedOf(context))),
          Text(shown, style: text.bodyLarge),
        ],
      ),
    );
  }
}
