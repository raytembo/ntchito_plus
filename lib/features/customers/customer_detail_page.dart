import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/format.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/primary_button.dart';
import 'customer.dart';
import 'customers_providers.dart';
import '../../core/theme/colors.dart';

/// All fields of one customer, with Edit and Delete for people who can write.
class CustomerDetailPage extends ConsumerStatefulWidget {
  const CustomerDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<CustomerDetailPage> createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends ConsumerState<CustomerDetailPage> {
  bool _deleting = false;

  Future<void> _delete(Customer customer) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete customer?',
      message: '${customer.name} will be removed. This cannot be undone.',
      confirmLabel: 'Delete customer',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(customersRepositoryProvider).delete(widget.id);
      ref.invalidate(customersListProvider);
      ref.invalidate(allCustomersProvider);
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

  @override
  Widget build(BuildContext context) {
    final canWrite = ref.watch(canWriteProvider);
    final organizationCurrency = ref.watch(currentOrganizationProvider)?.baseCurrency;

    return Scaffold(
      appBar: AppBar(title: const Text('Customer')),
      body: AsyncValueView<Customer>(
        value: ref.watch(customerProvider(widget.id)),
        onRetry: () => ref.invalidate(customerProvider(widget.id)),
        data: (customer) => ListView(
          padding: const EdgeInsets.all(NtSpace.s4),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NtSpace.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: NtSpace.s4),
                    _Row('Code', customer.code),
                    _Row('Email', customer.email),
                    _Row('Phone', customer.phone),
                    _Row('Address', customer.address),
                    _Row('Tax number', customer.taxNumber),
                    _Row(
                      'Credit limit',
                      Money.format(
                        customer.creditLimit,
                        customer.currency ?? organizationCurrency ?? 'MWK',
                      ),
                    ),
                    _Row('Payment terms', customer.termsLabel),
                    _Row('Currency', customer.currency),
                    _Row('Status', customer.isActive ? 'Active' : 'Inactive'),
                    _Row('Added', Dates.formatTimestamp(customer.createdAt)),
                    _Row(
                      'Last changed',
                      Dates.formatTimestamp(customer.updatedAt),
                    ),
                  ],
                ),
              ),
            ),
            if (canWrite) ...[
              const SizedBox(height: NtSpace.s4),
              PrimaryButton(
                label: 'Edit customer',
                onPressed: _deleting
                    ? null
                    : () => context.push(
                        '/contacts/customers/${customer.id}/edit',
                      ),
              ),
              const SizedBox(height: NtSpace.s3),
              _DeleteButton(
                label: 'Delete customer',
                busy: _deleting,
                onPressed: () => _delete(customer),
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

/// Delete is rose, never orange: orange is for the one main action.
class _DeleteButton extends StatelessWidget {
  const _DeleteButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return SizedBox(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: error,
          side: BorderSide(color: error),
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? SizedBox(
                width: NtSpace.s4,
                height: NtSpace.s4,
                child: CircularProgressIndicator(
                  strokeWidth: NtSize.focusBorder,
                  color: error,
                ),
              )
            : Text(label),
      ),
    );
  }
}
