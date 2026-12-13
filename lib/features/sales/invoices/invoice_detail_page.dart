import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/session/session.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/delete_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../customers/customers_providers.dart';
import '../payments/payment.dart';
import 'invoice.dart';
import 'invoice_sections.dart';
import 'invoices_providers.dart';

enum _Busy { none, issue, delete, voidInvoice }

/// One invoice: header, lines, and the server's totals. Actions depend on the
/// status: draft (Issue, Edit as new draft, Delete), issued or partially paid
/// (Record payment, Void), paid or void (none).
class InvoiceDetailPage extends ConsumerStatefulWidget {
  const InvoiceDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<InvoiceDetailPage> createState() => _InvoiceDetailPageState();
}

class _InvoiceDetailPageState extends ConsumerState<InvoiceDetailPage> {
  _Busy _busy = _Busy.none;

  void _showError(ApiException e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
  }

  /// Opens the payment form with this customer and invoice chosen. When the
  /// user comes back, the invoice is loaded again so it shows the new status,
  /// amount paid and balance due.
  Future<void> _recordPayment(Invoice invoice) async {
    await context.push(
      '/sales/payments/new',
      extra: PaymentPreset(
        customerId: invoice.customerId,
        invoiceId: invoice.id,
        currency: invoice.currency,
        balanceDue: invoice.balanceDue,
      ),
    );
    if (!mounted) return;
    ref.invalidate(invoiceProvider(widget.id));
    ref.invalidate(invoicesListProvider);
    ref.invalidate(recentInvoicesProvider);
  }

  Future<void> _issue() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Issue invoice?',
      message:
          'It gets an invoice number and can no longer be changed or deleted.',
      confirmLabel: 'Issue invoice',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = _Busy.issue);
    try {
      await ref.read(invoicesRepositoryProvider).issue(widget.id);
      ref.invalidate(invoiceProvider(widget.id));
      ref.invalidate(invoicesListProvider);
      ref.invalidate(recentInvoicesProvider);
    } on ApiException catch (e) {
      _showError(e);
    }
    if (mounted) setState(() => _busy = _Busy.none);
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete draft?',
      message: 'This draft will be removed. This cannot be undone.',
      confirmLabel: 'Delete draft',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = _Busy.delete);
    try {
      await ref.read(invoicesRepositoryProvider).delete(widget.id);
      ref.invalidate(invoicesListProvider);
      ref.invalidate(recentInvoicesProvider);
      if (mounted) context.pop();
      return;
    } on ApiException catch (e) {
      _showError(e);
    }
    if (mounted) setState(() => _busy = _Busy.none);
  }

  Future<void> _void() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Void invoice?',
      message: 'The invoice stays on record but no longer counts. This cannot be undone.',
      confirmLabel: 'Void invoice',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = _Busy.voidInvoice);
    try {
      await ref.read(invoicesRepositoryProvider).voidInvoice(widget.id);
      ref.invalidate(invoiceProvider(widget.id));
      ref.invalidate(invoicesListProvider);
      ref.invalidate(recentInvoicesProvider);
    } on ApiException catch (e) {
      // For example 409 when the invoice already has payments.
      _showError(e);
    }
    if (mounted) setState(() => _busy = _Busy.none);
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = ref.watch(canWriteProvider);
    final names = ref.watch(customerNamesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Invoice')),
      body: AsyncValueView<InvoiceDetail>(
        value: ref.watch(invoiceProvider(widget.id)),
        onRetry: () => ref.invalidate(invoiceProvider(widget.id)),
        data: (detail) {
          final invoice = detail.invoice;
          final busy = _busy != _Busy.none;
          return RefreshIndicator(
            onRefresh: () async {
              await ref.refresh(invoiceProvider(widget.id).future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(NtSpace.s4),
              children: [
                InvoiceHeader(
                  invoice: invoice,
                  customerName: customerNameFor(names, invoice.customerId),
                ),
                const SizedBox(height: NtSpace.s4),
                InvoiceLines(items: detail.items, currency: invoice.currency),
                const SizedBox(height: NtSpace.s4),
                InvoiceTotals(invoice: invoice),
                if (canWrite && invoice.isDraft) ...[
                  const SizedBox(height: NtSpace.s5),
                  PrimaryButton(
                    label: 'Issue invoice',
                    loading: _busy == _Busy.issue,
                    onPressed: busy && _busy != _Busy.issue ? null : _issue,
                  ),
                  const SizedBox(height: NtSpace.s3),
                  SecondaryButton(
                    label: 'Edit as new draft',
                    // The old draft is deleted only after the new one is saved.
                    onPressed: busy
                        ? null
                        : () => context.push('/sales/new', extra: detail),
                  ),
                  const SizedBox(height: NtSpace.s3),
                  DeleteButton(
                    label: 'Delete draft',
                    busy: _busy == _Busy.delete,
                    onPressed: busy ? () {} : _delete,
                  ),
                ],
                if (canWrite && invoice.isOpen) ...[
                  const SizedBox(height: NtSpace.s5),
                  PrimaryButton(
                    label: 'Record payment',
                    onPressed: busy ? null : () => _recordPayment(invoice),
                  ),
                  const SizedBox(height: NtSpace.s3),
                  DeleteButton(
                    label: 'Void invoice',
                    busy: _busy == _Busy.voidInvoice,
                    onPressed: busy ? () {} : _void,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
