import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/form_utils.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/field_block.dart';
import '../../../core/widgets/money_field.dart';
import '../../catalog/products/products_providers.dart';
import 'invoice.dart';

/// Active products as drop-down options for an invoice line.
final invoiceProductChoicesProvider = Provider<AsyncValue<List<Choice>>>(
  (ref) => ref
      .watch(allProductsProvider)
      .whenData(
        (list) => [
          for (final p in list)
            if (p.isActive) Choice(p.id, '${p.name} (${p.sku})'),
        ],
      ),
);

/// The boxes of one invoice line while the form is open. The form owns the
/// drafts and disposes them.
class InvoiceLineDraft {
  InvoiceLineDraft({
    this.productId,
    String description = '',
    String quantity = '1',
    String unitPrice = '',
    String discountPct = '',
    String taxRate = '',
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: quantity),
       unitPrice = TextEditingController(text: unitPrice),
       discountPct = TextEditingController(text: discountPct),
       taxRate = TextEditingController(text: taxRate);

  /// Copies a saved line (used by "Edit as new draft").
  factory InvoiceLineDraft.fromItem(InvoiceItem item) => InvoiceLineDraft(
    productId: item.productId,
    description: item.description,
    quantity: numberText(item.quantity),
    unitPrice: numberText(item.unitPrice),
    discountPct: item.discountPct > 0 ? numberText(item.discountPct) : '',
    taxRate: numberText(item.taxRate),
  );

  String? productId;
  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController unitPrice;
  final TextEditingController discountPct;
  final TextEditingController taxRate;

  void dispose() {
    description.dispose();
    quantity.dispose();
    unitPrice.dispose();
    discountPct.dispose();
    taxRate.dispose();
  }

  /// Only the boxes the user filled in are sent.
  InvoiceItemInput toInput() => InvoiceItemInput(
    productId: productId,
    description: emptyToNull(description.text),
    quantity: double.parse(quantity.text.trim()),
    unitPrice: double.tryParse(unitPrice.text.trim()),
    discountPct: double.tryParse(discountPct.text.trim()),
    taxRate: double.tryParse(taxRate.text.trim()),
  );
}

String? _validatePercent(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final number = double.tryParse(text);
  if (number == null || number < 0 || number > 100) {
    return 'Enter a percent between 0 and 100.';
  }
  return null;
}

/// One line of the invoice form: a product OR a free description, quantity,
/// unit price, discount and tax rate. No amounts are calculated here.
class InvoiceLineCard extends StatelessWidget {
  const InvoiceLineCard({
    super.key,
    required this.number,
    required this.draft,
    required this.productChoices,
    required this.currency,
    required this.canRemove,
    required this.onRemove,
    required this.onProductChanged,
    required this.onRetryProducts,
    this.productPriceHint,
  });

  final int number;
  final InvoiceLineDraft draft;
  final AsyncValue<List<Choice>> productChoices;
  final String currency;
  final bool canRemove;
  final VoidCallback onRemove;
  final ValueChanged<String?> onProductChanged;
  final VoidCallback onRetryProducts;

  /// The chosen product's price, shown as a hint only.
  final String? productPriceHint;

  @override
  Widget build(BuildContext context) {
    final hasProduct = draft.productId != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Line $number',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (canRemove)
                  IconButton(
                    tooltip: 'Remove line $number',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: onRemove,
                  ),
              ],
            ),
            const SizedBox(height: NtSpace.s2),
            FieldBlock(
              label: 'Product (optional)',
              field: ChoiceField(
                choices: productChoices,
                value: draft.productId,
                noneLabel: 'No product (free text)',
                onChanged: onProductChanged,
                onRetry: onRetryProducts,
              ),
            ),
            FieldBlock(
              label: hasProduct ? 'Description (optional)' : 'Description',
              field: TextFormField(
                controller: draft.description,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: (v) => !hasProduct && (v ?? '').trim().isEmpty
                    ? 'Enter a description or choose a product.'
                    : null,
              ),
            ),
            FieldBlock(
              label: 'Quantity',
              field: TextFormField(
                controller: draft.quantity,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final quantity = double.tryParse((v ?? '').trim());
                  if (quantity == null || quantity <= 0) {
                    return 'Enter a quantity greater than 0.';
                  }
                  return null;
                },
              ),
            ),
            FieldBlock(
              label: hasProduct ? 'Unit price (optional)' : 'Unit price',
              field: MoneyField(
                controller: draft.unitPrice,
                currency: currency,
                helperText: hasProduct && productPriceHint != null
                    ? 'Product price: $productPriceHint. Leave empty to use it.'
                    : null,
                validator: (v) {
                  if (!hasProduct && (v ?? '').trim().isEmpty) {
                    return 'Enter a unit price.';
                  }
                  return validateAmount(v);
                },
              ),
            ),
            FieldBlock(
              label: 'Discount % (optional)',
              field: TextFormField(
                controller: draft.discountPct,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textInputAction: TextInputAction.next,
                validator: _validatePercent,
              ),
            ),
            FieldBlock(
              label: 'Tax rate % (optional)',
              field: TextFormField(
                controller: draft.taxRate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                textInputAction: TextInputAction.done,
                validator: _validatePercent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
