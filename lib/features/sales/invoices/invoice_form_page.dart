import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/form_utils.dart';
import '../../../core/format.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/field_block.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../catalog/products/product.dart';
import '../../catalog/products/products_providers.dart';
import '../../customers/customers_providers.dart';
import 'invoice.dart';
import 'invoice_line_editor.dart';
import 'invoices_providers.dart';
import '../../../core/theme/colors.dart';

/// Create a draft invoice. There are NO totals on this screen: the app does
/// not calculate money. After saving, the detail page shows the server's numbers.
///
/// With [prefill] (from "Edit as new draft") the form starts as a copy of that
/// draft, and the old draft is deleted only after the new one is saved.
class InvoiceFormPage extends ConsumerStatefulWidget {
  const InvoiceFormPage({super.key, this.prefill});

  final InvoiceDetail? prefill;

  @override
  ConsumerState<InvoiceFormPage> createState() => _InvoiceFormPageState();
}

class _InvoiceFormPageState extends ConsumerState<InvoiceFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _currency = TextEditingController();
  final _exchangeRate = TextEditingController();
  final _notes = TextEditingController();
  final _lines = <InvoiceLineDraft>[];
  String? _customerId;
  DateTime? _issueDate;
  DateTime? _dueDate;
  bool _taxInclusive = false;
  bool _saving = false;
  ApiException? _error;
  String? _selectionError;

  String get _baseCurrency =>
      ref.read(currentOrganizationProvider)?.baseCurrency ?? 'MWK';

  /// Typed currency, or the base currency when the box is empty.
  String get _currencyCode {
    final typed = _currency.text.trim().toUpperCase();
    return typed.isEmpty ? _baseCurrency : typed;
  }

  /// The exchange rate is asked for only when the currency is not the base one.
  bool get _isForeign => _currencyCode != _baseCurrency;

  @override
  void initState() {
    super.initState();
    final draft = widget.prefill;
    if (draft == null) {
      _currency.text = _baseCurrency;
      _lines.add(InvoiceLineDraft());
      return;
    }
    final invoice = draft.invoice;
    _customerId = invoice.customerId;
    _issueDate = DateTime.tryParse(invoice.issueDate ?? '');
    _dueDate = DateTime.tryParse(invoice.dueDate ?? '');
    _taxInclusive = invoice.taxInclusive;
    _notes.text = invoice.notes ?? '';
    _currency.text = invoice.currency.isEmpty ? _baseCurrency : invoice.currency;
    if (invoice.currency.isNotEmpty && invoice.currency != _baseCurrency) {
      _exchangeRate.text = numberText(invoice.exchangeRate);
    }
    _lines.addAll(draft.items.map(InvoiceLineDraft.fromItem));
    if (_lines.isEmpty) _lines.add(InvoiceLineDraft());
  }

  @override
  void dispose() {
    _currency.dispose();
    _exchangeRate.dispose();
    _notes.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  void _addLine() => setState(() => _lines.add(InvoiceLineDraft()));

  void _removeLine(InvoiceLineDraft line) {
    setState(() => _lines.remove(line));
    // The boxes may still be on screen for one more frame, so dispose after it.
    WidgetsBinding.instance.addPostFrameCallback((_) => line.dispose());
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(
      () => _selectionError = _customerId == null ? 'Choose a customer.' : null,
    );
    if (_saving || !valid || _customerId == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    final input = InvoiceInput(
      customerId: _customerId!,
      issueDate: _issueDate == null ? null : Dates.toApiDate(_issueDate!),
      dueDate: _dueDate == null ? null : Dates.toApiDate(_dueDate!),
      currency: emptyToNull(_currency.text)?.toUpperCase(),
      exchangeRate: _isForeign ? double.parse(_exchangeRate.text.trim()) : null,
      taxInclusive: _taxInclusive,
      notes: emptyToNull(_notes.text),
      items: [for (final line in _lines) line.toInput()],
    );
    try {
      final repository = ref.read(invoicesRepositoryProvider);
      final newId = await repository.create(input);

      // "Edit as new draft": delete the old draft only now that the new one exists.
      final old = widget.prefill;
      String? warning;
      if (old != null) {
        try {
          await repository.delete(old.invoice.id);
        } on ApiException catch (e) {
          warning = 'The new draft was saved, but the old one was not deleted: ${e.message}';
        }
      }
      ref.invalidate(invoicesListProvider);
      ref.invalidate(recentInvoicesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(warning ?? 'Draft saved.')),
      );
      // go (not push) so Back from the new invoice returns to the list.
      context.go('/sales/$newId');
      return;
    } on ApiException catch (e) {
      // For example 400 when a foreign currency has no exchange rate.
      if (mounted) setState(() => _error = e);
    } catch (e) {
      debugPrint('Saving an invoice failed unexpectedly: $e');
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
    final error = _error;
    final text = Theme.of(context).textTheme;
    final products = ref.watch(allProductsProvider);
    final productChoices = ref.watch(invoiceProductChoicesProvider);

    String? priceHint(String? productId) {
      if (productId == null || products is! AsyncData<List<Product>>) return null;
      for (final p in products.value) {
        if (p.id == productId) return Money.format(p.salePrice, _baseCurrency);
      }
      return null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.prefill == null ? 'New invoice' : 'Edit as new draft'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          if (widget.prefill != null)
            Padding(
              padding: const EdgeInsets.only(bottom: NtSpace.s4),
              child: Text(
                'The old draft is deleted after this one is saved.',
                style: text.bodyMedium?.copyWith(color: mutedOf(context)),
              ),
            ),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Customer',
                  field: ChoiceField(
                    choices: ref.watch(customerChoicesProvider),
                    value: _customerId,
                    noneLabel: 'Choose a customer',
                    onChanged: (value) => setState(() => _customerId = value),
                    onRetry: () => ref.invalidate(allCustomersProvider),
                  ),
                ),
                FieldBlock(
                  label: 'Issue date (optional)',
                  field: DateField(
                    value: _issueDate,
                    hint: 'Today, if left empty',
                    onChanged: (value) => setState(() => _issueDate = value),
                  ),
                ),
                FieldBlock(
                  label: 'Due date (optional)',
                  field: DateField(
                    value: _dueDate,
                    hint: "From the customer's terms, if left empty",
                    onChanged: (value) => setState(() => _dueDate = value),
                  ),
                ),
                FieldBlock(
                  label: 'Currency',
                  field: TextFormField(
                    controller: _currency,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [LengthLimitingTextInputFormatter(3)],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_isForeign)
                  FieldBlock(
                    label: 'Exchange rate',
                    field: TextFormField(
                      controller: _exchangeRate,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        helperText: '1 $_currencyCode = ? $_baseCurrency',
                      ),
                      validator: (v) {
                        final rate = double.tryParse((v ?? '').trim());
                        if (rate == null || rate <= 0) {
                          return 'Enter the exchange rate.';
                        }
                        return null;
                      },
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Prices include tax'),
                  value: _taxInclusive,
                  onChanged: (value) => setState(() => _taxInclusive = value),
                ),
                const SizedBox(height: NtSpace.s3),
                Text('Lines', style: text.titleLarge),
                const SizedBox(height: NtSpace.s3),
                for (var i = 0; i < _lines.length; i++) ...[
                  InvoiceLineCard(
                    key: ObjectKey(_lines[i]),
                    number: i + 1,
                    draft: _lines[i],
                    productChoices: productChoices,
                    currency: _currencyCode,
                    productPriceHint: priceHint(_lines[i].productId),
                    canRemove: _lines.length > 1,
                    onRemove: () => _removeLine(_lines[i]),
                    onProductChanged: (id) =>
                        setState(() => _lines[i].productId = id),
                    onRetryProducts: () => ref.invalidate(allProductsProvider),
                  ),
                  const SizedBox(height: NtSpace.s3),
                ],
                SecondaryButton(label: 'Add line', onPressed: _addLine),
                const SizedBox(height: NtSpace.s5),
                FieldBlock(
                  label: 'Notes (optional)',
                  field: TextFormField(
                    controller: _notes,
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
                  label: 'Create invoice',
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
