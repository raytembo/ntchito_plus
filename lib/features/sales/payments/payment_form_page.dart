import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/form_utils.dart';
import '../../../core/format.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/choice_field.dart';
import '../../../core/widgets/date_time_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/field_block.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/money_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../customers/customers_providers.dart';
import '../invoices/invoice.dart';
import '../invoices/invoices_providers.dart';
import 'payment.dart';
import 'payment_allocations.dart';
import 'payments_providers.dart';

final _methodChoices = AsyncValue<List<Choice>>.data([
  for (final entry in paymentMethodLabels.entries) Choice(entry.key, entry.value),
]);

/// Record a payment and apply it to invoices. Opened from an invoice's
/// "Record payment" ([preset]) or from the Payments list.
///
/// RETRY SAFETY: one idempotency key is created when this form opens and sent
/// on every attempt. If the connection drops mid-save, Retry is safe: the
/// server returns the original payment instead of creating a second one.
class PaymentFormPage extends ConsumerStatefulWidget {
  const PaymentFormPage({super.key, this.preset});

  final PaymentPreset? preset;

  @override
  ConsumerState<PaymentFormPage> createState() => _PaymentFormPageState();
}

class _PaymentFormPageState extends ConsumerState<PaymentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  final _currency = TextEditingController();
  final _exchangeRate = TextEditingController();
  final _allocations = <String, TextEditingController>{};

  /// Created once per form, never regenerated.
  final String _idempotencyKey = const Uuid().v4();

  String? _customerId;
  String? _method = 'cash';
  DateTime _paidAt = DateTime.now();
  bool _saving = false;
  ApiException? _error;
  String? _selectionError;

  String get _baseCurrency =>
      ref.read(currentOrganizationProvider)?.baseCurrency ?? 'MWK';

  String get _currencyCode {
    final typed = _currency.text.trim().toUpperCase();
    return typed.isEmpty ? _baseCurrency : typed;
  }

  bool get _isForeign => _currencyCode != _baseCurrency;

  @override
  void initState() {
    super.initState();
    final preset = widget.preset;
    if (preset == null) {
      _currency.text = _baseCurrency;
      return;
    }
    _customerId = preset.customerId;
    _currency.text = preset.currency.isEmpty ? _baseCurrency : preset.currency;
    // The server's balance, copied as is.
    _amount.text = numberText(preset.balanceDue);
  }

  @override
  void dispose() {
    for (final controller in [
      _amount,
      _reference,
      _notes,
      _currency,
      _exchangeRate,
      ..._allocations.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// The amount box of an invoice, created on first use. The invoice the user
  /// came from starts with its balance due filled in.
  TextEditingController _controllerFor(Invoice invoice) =>
      _allocations.putIfAbsent(
        invoice.id,
        () => TextEditingController(
          text: widget.preset?.invoiceId == invoice.id
              ? numberText(invoice.balanceDue)
              : '',
        ),
      );

  void _clearAllocations() {
    final old = _allocations.values.toList();
    _allocations.clear();
    // The old boxes are still on screen for one more frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in old) {
        controller.dispose();
      }
    });
  }

  /// Only the amounts the user typed for invoices that are on screen.
  List<AllocationInput> _collectAllocations() {
    final customerId = _customerId;
    if (customerId == null) return const [];
    final payable = ref.read(payableInvoicesProvider(customerId));
    if (payable is! AsyncData<List<Invoice>>) return const [];
    final result = <AllocationInput>[];
    for (final invoice in invoicesForPayment(payable.value, _currencyCode)) {
      final amount = double.tryParse(_allocations[invoice.id]?.text.trim() ?? '');
      if (amount != null && amount > 0) {
        result.add(AllocationInput(salesInvoiceId: invoice.id, amount: amount));
      }
    }
    return result;
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    final missing = _customerId == null || _method == null;
    setState(
      () => _selectionError = missing
          ? 'Choose a customer and a payment method.'
          : null,
    );
    if (_saving || !valid || missing) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    final customerId = _customerId!;
    final input = PaymentInput(
      customerId: customerId,
      method: _method!,
      amount: double.parse(_amount.text.trim()),
      idempotencyKey: _idempotencyKey,
      paidAt: Dates.toApiTimestamp(_paidAt),
      currency: _currencyCode,
      exchangeRate: _isForeign ? double.parse(_exchangeRate.text.trim()) : null,
      reference: emptyToNull(_reference.text),
      notes: emptyToNull(_notes.text),
      allocations: _collectAllocations(),
    );
    try {
      // 201 (new) and 200 (same key seen before) both come back as success.
      final detail = await ref.read(paymentsRepositoryProvider).create(input);
      ref.invalidate(paymentsListProvider);
      ref.invalidate(invoicesListProvider);
      ref.invalidate(recentInvoicesProvider);
      ref.invalidate(payableInvoicesProvider(customerId));
      final preset = widget.preset;
      if (preset != null) ref.invalidate(invoiceProvider(preset.invoiceId));
      if (!mounted) return;

      final payment = detail.payment;
      final unallocated = Money.format(
        payment.unallocated,
        payment.currency.isEmpty ? _currencyCode : payment.currency,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment recorded. Unallocated: $unallocated.')),
      );
      if (preset != null) {
        context.pop(); // back to the invoice, which refreshes itself
      } else {
        context.pushReplacement('/sales/payments/${payment.id}');
      }
      return;
    } on ApiException catch (e) {
      // 400 or 409: the server's message says what is wrong. Nothing was saved.
      // No response (status 0): Retry is safe, the same key is sent again.
      if (mounted) setState(() => _error = e);
    } catch (e) {
      // Unexpected (for example an unreadable answer). The payment may exist,
      // and Retry is still safe because the key is the same.
      debugPrint('Recording a payment failed unexpectedly: $e');
      if (mounted) {
        setState(
          () => _error = const ApiException(
            0,
            'Cannot confirm the payment was saved. Try again: it will not be recorded twice.',
          ),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canWriteProvider)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record payment')),
        body: const EmptyState(message: 'Your role cannot record payments.'),
      );
    }

    final text = Theme.of(context).textTheme;
    final names = ref.watch(customerNamesProvider);
    final customerId = _customerId;
    final mobileMoney = isMobileMoney(_method);
    final error = _error;

    return Scaffold(
      appBar: AppBar(title: const Text('Record payment')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldBlock(
                  label: 'Customer',
                  field: widget.preset != null
                      ? InputDecorator(
                          decoration: const InputDecoration(),
                          child: Text(
                            customerNameFor(names, widget.preset!.customerId),
                            style: text.bodyLarge,
                          ),
                        )
                      : ChoiceField(
                          choices: ref.watch(customerChoicesProvider),
                          value: customerId,
                          noneLabel: 'Choose a customer',
                          onChanged: (value) => setState(() {
                            _customerId = value;
                            _clearAllocations();
                          }),
                          onRetry: () => ref.invalidate(allCustomersProvider),
                        ),
                ),
                FieldBlock(
                  label: 'Method',
                  field: ChoiceField(
                    choices: _methodChoices,
                    value: _method,
                    noneLabel: 'Choose a method',
                    onChanged: (value) => setState(() => _method = value),
                    onRetry: () {},
                  ),
                ),
                // Mobile money: the transaction id is asked for right here.
                FieldBlock(
                  label: mobileMoney ? 'Transaction ID' : 'Reference (optional)',
                  field: TextFormField(
                    controller: _reference,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: mobileMoney ? 'e.g. AM123456' : null,
                      helperText: mobileMoney
                          ? 'The ID from the mobile money message.'
                          : null,
                    ),
                  ),
                ),
                FieldBlock(
                  label: 'Amount',
                  field: MoneyField(
                    controller: _amount,
                    currency: _currencyCode,
                    validator: (v) {
                      final amount = double.tryParse((v ?? '').trim());
                      if (amount == null || amount <= 0) {
                        return 'Enter an amount greater than 0.';
                      }
                      return null;
                    },
                  ),
                ),
                FieldBlock(
                  label: 'Paid at',
                  field: DateTimeField(
                    value: _paidAt,
                    onChanged: (value) => setState(() => _paidAt = value),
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
                FieldBlock(
                  label: 'Notes (optional)',
                  field: TextFormField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                PaymentAllocationsSection(
                  customerChosen: customerId != null,
                  invoices: customerId == null
                      ? const AsyncValue.data(<Invoice>[])
                      : ref.watch(payableInvoicesProvider(customerId)),
                  currency: _currencyCode,
                  controllerFor: _controllerFor,
                  onRetry: () {
                    if (customerId != null) {
                      ref.invalidate(payableInvoicesProvider(customerId));
                    }
                  },
                ),
                const SizedBox(height: NtSpace.s5),
                if (_selectionError != null)
                  InlineError(message: _selectionError!),
                if (error != null)
                  InlineError(
                    message: error.message,
                    // Safe to repeat: the same idempotency key is sent again.
                    onRetry: error.isNetwork && !_saving ? _submit : null,
                  ),
                PrimaryButton(
                  label: 'Record payment',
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
