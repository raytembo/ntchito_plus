import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/form_utils.dart';
import '../../../core/format.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/inline_error.dart';
import '../../../core/widgets/money_field.dart';
import '../invoices/invoice.dart';

/// The unpaid invoices of the chosen customer that are in the payment's
/// currency. The form and this section share it.
List<Invoice> invoicesForPayment(List<Invoice> payable, String currency) => [
  for (final invoice in payable)
    if (invoice.currency == currency) invoice,
];

String? _validateAllocation(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null; // empty means: do not apply to this invoice
  final amount = double.tryParse(text);
  if (amount == null || amount <= 0) {
    return 'Enter an amount greater than 0, or leave it empty.';
  }
  return null;
}

/// "Apply to invoices": one row per unpaid invoice with an amount box and a
/// "Pay in full" button. The app does NOT add these up or work out what is
/// left; the server checks the totals and its message is shown on the form.
class PaymentAllocationsSection extends StatelessWidget {
  const PaymentAllocationsSection({
    super.key,
    required this.customerChosen,
    required this.invoices,
    required this.currency,
    required this.controllerFor,
    required this.onRetry,
  });

  final bool customerChosen;
  final AsyncValue<List<Invoice>> invoices;
  final String currency;

  /// The amount box of an invoice. The form owns and disposes the controllers.
  final TextEditingController Function(Invoice invoice) controllerFor;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: NtColors.muted);

    final Widget content;
    if (!customerChosen) {
      content = Text(
        'Choose a customer to see their unpaid invoices.',
        style: muted,
      );
    } else {
      content = invoices.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => InlineError(
          message: error is ApiException ? error.message : error.toString(),
          onRetry: onRetry,
        ),
        data: (payable) {
          final rows = invoicesForPayment(payable, currency);
          if (rows.isEmpty) {
            return Text(
              'No unpaid invoices in $currency. The payment is saved as a '
              'deposit for this customer.',
              style: muted,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final invoice in rows)
                _AllocationRow(
                  key: ValueKey(invoice.id),
                  invoice: invoice,
                  controller: controllerFor(invoice),
                ),
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Apply to invoices', style: text.titleLarge),
        const SizedBox(height: NtSpace.s1),
        Text(
          'Optional. Money you do not apply is kept as a deposit.',
          style: muted,
        ),
        const SizedBox(height: NtSpace.s3),
        content,
      ],
    );
  }
}

class _AllocationRow extends StatelessWidget {
  const _AllocationRow({
    super.key,
    required this.invoice,
    required this.controller,
  });

  final Invoice invoice;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: NtSpace.s3),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(NtSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(invoice.number ?? 'Draft', style: text.titleMedium),
              Text(
                'Balance due ${Money.format(invoice.balanceDue, invoice.currency)}',
                style: text.bodyMedium?.copyWith(color: NtColors.muted),
              ),
              const SizedBox(height: NtSpace.s3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: MoneyField(
                      controller: controller,
                      currency: invoice.currency,
                      validator: _validateAllocation,
                    ),
                  ),
                  const SizedBox(width: NtSpace.s2),
                  // Copies the server's balance_due as is. No arithmetic.
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () =>
                        controller.text = numberText(invoice.balanceDue),
                    child: const Text('Pay in full'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
