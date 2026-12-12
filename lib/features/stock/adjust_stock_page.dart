import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/form_utils.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/choice_field.dart';
import '../../core/widgets/field_block.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/money_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../catalog/products/products_providers.dart';
import '../catalog/warehouses/warehouses_providers.dart';
import 'stock_movement.dart';
import 'stock_providers.dart';

enum _Direction { stockIn, stockOut }

/// Add stock (In) or remove stock (Out) for one product in one warehouse.
/// The app sends a positive number for In and a negative number for Out.
class AdjustStockPage extends ConsumerStatefulWidget {
  const AdjustStockPage({super.key});

  @override
  ConsumerState<AdjustStockPage> createState() => _AdjustStockPageState();
}

class _AdjustStockPageState extends ConsumerState<AdjustStockPage> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _unitCost = TextEditingController();
  final _note = TextEditingController();
  String? _productId;
  String? _warehouseId;
  _Direction _direction = _Direction.stockIn;
  bool _saving = false;
  ApiException? _error;
  String? _selectionError; // product or warehouse not chosen

  @override
  void dispose() {
    _quantity.dispose();
    _unitCost.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    final missing = _productId == null || _warehouseId == null;
    setState(
      () => _selectionError = missing
          ? 'Choose a product and a warehouse.'
          : null,
    );
    if (_saving || !valid || missing) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    final quantity = double.parse(_quantity.text.trim());
    final isIn = _direction == _Direction.stockIn;
    final input = StockAdjustmentInput(
      productId: _productId!,
      warehouseId: _warehouseId!,
      quantity: isIn ? quantity : -quantity,
      // Empty means the server uses the product's cost price. Out needs no cost.
      unitCost: isIn ? double.tryParse(_unitCost.text.trim()) : null,
      note: emptyToNull(_note.text),
    );
    try {
      await ref.read(stockRepositoryProvider).adjust(input);
      ref.invalidate(stockLevelsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock adjusted.')),
      );
      context.pop();
      return;
    } on ApiException catch (e) {
      // 409 means there is not enough stock to remove.
      if (mounted) {
        setState(
          () => _error = e.status == 409
              ? ApiException(
                  409,
                  '${e.message}. Check the quantity and try again.',
                )
              : e,
        );
      }
    } catch (e) {
      debugPrint('Adjusting stock failed unexpectedly: $e');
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
    final currency = ref.watch(currentOrganizationProvider)?.baseCurrency ?? 'MWK';
    final isIn = _direction == _Direction.stockIn;
    final scheme = Theme.of(context).colorScheme;
    final error = _error;

    return Scaffold(
      appBar: AppBar(title: const Text('Adjust stock')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Product',
                  field: ChoiceField(
                    choices: ref.watch(trackedProductChoicesProvider),
                    value: _productId,
                    noneLabel: 'Choose a product',
                    onChanged: (value) => setState(() => _productId = value),
                    onRetry: () => ref.invalidate(allProductsProvider),
                  ),
                ),
                FieldBlock(
                  label: 'Warehouse',
                  field: ChoiceField(
                    choices: ref.watch(warehouseChoicesProvider),
                    value: _warehouseId,
                    noneLabel: 'Choose a warehouse',
                    onChanged: (value) => setState(() => _warehouseId = value),
                    onRetry: () => ref.invalidate(warehousesProvider),
                  ),
                ),
                FieldBlock(
                  label: 'Direction',
                  field: SegmentedButton<_Direction>(
                    // Selected = ink fill plus a check mark, not orange.
                    style: SegmentedButton.styleFrom(
                      minimumSize: const Size(0, NtSize.controlHeight),
                      selectedBackgroundColor: scheme.onSurface,
                      selectedForegroundColor: scheme.surface,
                    ),
                    segments: const [
                      ButtonSegment(
                        value: _Direction.stockIn,
                        label: Text('In (add)'),
                      ),
                      ButtonSegment(
                        value: _Direction.stockOut,
                        label: Text('Out (remove)'),
                      ),
                    ],
                    selected: {_direction},
                    onSelectionChanged: (selection) =>
                        setState(() => _direction = selection.first),
                  ),
                ),
                FieldBlock(
                  label: 'Quantity',
                  field: TextFormField(
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(hintText: '0'),
                    validator: (v) {
                      final quantity = double.tryParse((v ?? '').trim());
                      if (quantity == null || quantity <= 0) {
                        return 'Enter a quantity greater than 0.';
                      }
                      return null;
                    },
                  ),
                ),
                // Cost only matters when stock comes in.
                if (isIn)
                  FieldBlock(
                    label: 'Unit cost (optional)',
                    field: MoneyField(
                      controller: _unitCost,
                      currency: currency,
                      helperText:
                          "Leave empty to use the product's cost price.",
                    ),
                  ),
                FieldBlock(
                  label: 'Note (optional)',
                  field: TextFormField(
                    controller: _note,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                if (_selectionError != null)
                  InlineError(message: _selectionError!),
                if (error != null)
                  InlineError(
                    message: error.message,
                    onRetry: error.isNetwork && !_saving ? _submit : null,
                  ),
                PrimaryButton(
                  label: isIn ? 'Add stock' : 'Remove stock',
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
