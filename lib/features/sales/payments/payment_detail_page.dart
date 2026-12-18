import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../customers/customers_providers.dart';
import '../invoices/invoices_providers.dart';
import 'payment.dart';
import 'payments_providers.dart';
import '../../../core/theme/colors.dart';

/// One payment: method, amount, reference, the server's unallocated figure, and
/// the invoices it was applied to. Nothing here is calculated in the app.
class PaymentDetailPage extends ConsumerWidget {
  const PaymentDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(customerNamesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: AsyncValueView<PaymentDetail>(
        value: ref.watch(paymentProvider(id)),
        onRetry: () => ref.invalidate(paymentProvider(id)),
        data: (detail) {
          final payment = detail.payment;
          final text = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.all(NtSpace.s4),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NtSpace.s5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment.number.isEmpty ? 'Payment' : payment.number,
                        style: text.titleLarge,
                      ),
                      const SizedBox(height: NtSpace.s4),
                      _Field('Customer', customerNameFor(names, payment.customerId)),
                      _Field('Method', paymentMethodLabel(payment.method)),
                      _Field(
                        isMobileMoney(payment.method) ? 'Transaction ID' : 'Reference',
                        payment.reference,
                      ),
                      _Field('Amount', Money.format(payment.amount, payment.currency)),
                      _Field(
                        'Unallocated',
                        Money.format(payment.unallocated, payment.currency),
                      ),
                      _Field('Paid at', Dates.formatTimestamp(payment.paidAt)),
                      _Field('Notes', payment.notes),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: NtSpace.s4),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NtSpace.s5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Applied to invoices', style: text.titleLarge),
                      const SizedBox(height: NtSpace.s3),
                      if (detail.allocations.isEmpty)
                        Text(
                          'Not applied to any invoice. The whole amount is a deposit.',
                          style: text.bodyMedium?.copyWith(color: mutedOf(context)),
                        )
                      else
                        for (final allocation in detail.allocations)
                          _AllocationLine(
                            allocation: allocation,
                            currency: payment.currency,
                          ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// An allocation with the invoice number, loaded from the invoice itself.
/// Tap to open the invoice.
class _AllocationLine extends ConsumerWidget {
  const _AllocationLine({required this.allocation, required this.currency});

  final PaymentAllocation allocation;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoice = ref.watch(invoiceProvider(allocation.salesInvoiceId));
    final number = invoice.when(
      data: (detail) => detail.invoice.number ?? 'Draft',
      loading: () => '…',
      error: (error, _) => 'Invoice',
    );
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(number),
      trailing: Text(
        Money.format(allocation.amount, currency),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      onTap: () => context.push('/sales/${allocation.salesInvoiceId}'),
    );
  }
}

/// A label with its value. Missing values show a dash.
class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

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
