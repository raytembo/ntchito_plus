import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/form_utils.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/field_block.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/money_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../categories/categories_providers.dart';
import '../tax_rates/tax_rates_providers.dart';
import 'product.dart';
import 'products_providers.dart';

/// Create (id is null) or edit a product. Edit loads the product first and
/// shows every field, because the server replaces the whole product on save.
class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _sku = TextEditingController();
  final _barcode = TextEditingController();
  final _unit = TextEditingController(text: 'each');
  final _costPrice = TextEditingController();
  final _salePrice = TextEditingController();
  final _reorder = TextEditingController();
  final _description = TextEditingController();
  String? _categoryId;
  String? _taxRateId;
  bool _trackStock = true;
  bool _active = true;

  late bool _loading = widget.id != null;
  String? _loadError;
  bool _saving = false;
  ApiException? _error;

  bool get _isEdit => widget.id != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _sku,
      _barcode,
      _unit,
      _costPrice,
      _salePrice,
      _reorder,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final product = await ref.read(productsRepositoryProvider).get(widget.id!);
      if (!mounted) return;
      _fill(product);
      setState(() => _loading = false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.message;
          _loading = false;
        });
      }
    }
  }

  void _fill(Product product) {
    _name.text = product.name;
    _sku.text = product.sku;
    _barcode.text = product.barcode ?? '';
    _unit.text = product.unit;
    _costPrice.text = numberText(product.costPrice);
    _salePrice.text = numberText(product.salePrice);
    _reorder.text = numberText(product.reorderLevel);
    _description.text = product.description ?? '';
    _categoryId = product.categoryId;
    _taxRateId = product.taxRateId;
    _trackStock = product.trackStock;
    _active = product.isActive;
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = ProductInput(
      categoryId: _categoryId,
      taxRateId: _taxRateId,
      sku: _sku.text.trim(),
      barcode: emptyToNull(_barcode.text),
      name: _name.text.trim(),
      description: emptyToNull(_description.text),
      unit: emptyToNull(_unit.text) ?? 'each',
      costPrice: double.tryParse(_costPrice.text.trim()) ?? 0,
      salePrice: double.tryParse(_salePrice.text.trim()) ?? 0,
      trackStock: _trackStock,
      reorderLevel: double.tryParse(_reorder.text.trim()) ?? 0,
      isActive: _active,
    );
    try {
      final repository = ref.read(productsRepositoryProvider);
      if (_isEdit) {
        await repository.update(widget.id!, input);
        ref.invalidate(productProvider(widget.id!));
      } else {
        await repository.create(input);
      }
      ref.invalidate(productsListProvider);
      ref.invalidate(allProductsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product saved.')),
      );
      context.pop();
      return;
    } on ApiException catch (e) {
      // For example 409 when the SKU is already used.
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving a product failed unexpectedly: $e');
      if (mounted) {
        setState(
          () => _error = const ApiException(
            500,
            'The server had a problem. Try again in a moment.',
          ),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Edit product' : 'New product';
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorView(message: _loadError!, onRetry: _load),
      );
    }

    final error = _error;
    final currency = ref.watch(currentOrganizationProvider)?.baseCurrency ?? 'MWK';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Name',
                  field: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the name.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'SKU',
                  field: TextFormField(
                    controller: _sku,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter the SKU.' : null,
                  ),
                ),
                FieldBlock(
                  label: 'Barcode (optional)',
                  field: TextFormField(
                    controller: _barcode,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                FieldBlock(
                  label: 'Category (optional)',
                  field: ChoiceField(
                    choices: ref.watch(categoryChoicesProvider),
                    value: _categoryId,
                    noneLabel: 'No category',
                    onChanged: (value) => setState(() => _categoryId = value),
                    onRetry: () => ref.invalidate(categoriesProvider),
                  ),
                ),
                FieldBlock(
                  label: 'Tax rate (optional)',
                  field: ChoiceField(
                    choices: ref.watch(taxRateChoicesProvider),
                    value: _taxRateId,
                    noneLabel: 'No tax rate',
                    onChanged: (value) => setState(() => _taxRateId = value),
                    onRetry: () => ref.invalidate(taxRatesProvider),
                  ),
                ),
                FieldBlock(
                  label: 'Unit',
                  field: TextFormField(
                    controller: _unit,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: 'each'),
                  ),
                ),
                FieldBlock(
                  label: 'Cost price',
                  field: MoneyField(controller: _costPrice, currency: currency),
                ),
                FieldBlock(
                  label: 'Sale price',
                  field: MoneyField(controller: _salePrice, currency: currency),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Track stock'),
                  subtitle: const Text('Turn off for services'),
                  value: _trackStock,
                  onChanged: (value) => setState(() => _trackStock = value),
                ),
                FieldBlock(
                  label: 'Reorder level',
                  field: TextFormField(
                    controller: _reorder,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: '0'),
                    validator: validateAmount,
                  ),
                ),
                FieldBlock(
                  label: 'Description (optional)',
                  field: TextFormField(
                    controller: _description,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                ),
                const SizedBox(height: NtSpace.s4),
                if (error != null)
                  InlineError(
                    message: error.message,
                    onRetry: error.isNetwork && !_saving ? _submit : null,
                  ),
                PrimaryButton(
                  label: _isEdit ? 'Save changes' : 'Create product',
                  loading: _saving,
                  onPressed: _submit,
                ),
                const SizedBox(height: NtSpace.s3),
                SecondaryButton(
                  label: 'Cancel',
                  onPressed: _saving ? null : () => context.pop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
