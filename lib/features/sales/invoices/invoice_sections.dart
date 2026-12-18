import 'package:material_ui/material_ui.dart';

import '../../../core/form_utils.dart';
import '../../../core/format.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/status_badge.dart';
import 'invoice.dart';
import '../../../core/theme/colors.dart';

/// The read-only blocks of the invoice detail page. Every number shown here
/// comes from the server; nothing is calculated in the app.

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

class InvoiceHeader extends StatelessWidget {
  const InvoiceHeader({super.key, required this.invoice, required this.customerName});

  final Invoice invoice;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    final issue = invoice.issueDate;
    final due = invoice.dueDate;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    invoice.number ?? 'Draft',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                StatusBadge(status: invoice.status),
              ],
            ),
            const SizedBox(height: NtSpace.s4),
            _Field('Customer', customerName),
            _Field(
              'Issue date',
              issue == null || issue.isEmpty ? null : Dates.formatDate(issue),
            ),
            _Field(
              'Due date',
              due == null || due.isEmpty ? null : Dates.formatDate(due),
            ),
            _Field(
              'Currency',
              invoice.currency.isEmpty
                  ? null
                  : '${invoice.currency} (rate ${numberText(invoice.exchangeRate)})',
            ),
            _Field('Prices include tax', invoice.taxInclusive ? 'Yes' : 'No'),
            _Field('Notes', invoice.notes),
          ],
        ),
      ),
    );
  }
}

/// The lines with the server's line totals.
class InvoiceLines extends StatelessWidget {
  const InvoiceLines({super.key, required this.items, required this.currency});

  final List<InvoiceItem> items;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Lines', style: text.titleLarge),
            for (final item in items) ...[
              const Divider(height: NtSpace.s5 * 2),
              Text(item.description, style: text.bodyLarge),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${numberText(item.quantity)} × '
                      '${Money.format(item.unitPrice, currency)}',
                      style: text.bodyMedium?.copyWith(color: mutedOf(context)),
                    ),
                  ),
                  Text(
                    Money.format(item.lineTotal, currency),
                    style: text.bodyLarge?.copyWith(fontWeight: NtFont.semibold),
                  ),
                ],
              ),
              if (item.discountPct > 0)
                Text(
                  'Discount ${numberText(item.discountPct)}%',
                  style: text.bodyMedium?.copyWith(color: mutedOf(context)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Subtotal, tax, total, paid and balance due, exactly as the server sent them.
class InvoiceTotals extends StatelessWidget {
  const InvoiceTotals({super.key, required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget row(String label, double value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: NtSpace.s1),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong ? text.bodyLarge?.copyWith(fontWeight: NtFont.bold) : text.bodyLarge,
            ),
          ),
          Text(
            Money.format(value, invoice.currency),
            style: strong
                ? text.bodyLarge?.copyWith(fontWeight: NtFont.bold)
                : text.bodyLarge,
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Column(
          children: [
            row('Subtotal', invoice.subtotal),
            row('Tax', invoice.taxTotal),
            row('Total', invoice.total, strong: true),
            row('Paid', invoice.amountPaid),
            if (invoice.amountCredited > 0) row('Credited', invoice.amountCredited),
            const Divider(),
            row('Balance due', invoice.balanceDue, strong: true),
          ],
        ),
      ),
    );
  }
}
