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
import 'supplier.dart';
import 'suppliers_providers.dart';
import '../../core/theme/colors.dart';

/// All fields of one supplier, with Edit and Delete for people who can write.
class SupplierDetailPage extends ConsumerStatefulWidget {
  const SupplierDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<SupplierDetailPage> createState() => _SupplierDetailPageState();
}

class _SupplierDetailPageState extends ConsumerState<SupplierDetailPage> {
  bool _deleting = false;

  Future<void> _delete(Supplier supplier) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete supplier?',
      message: '${supplier.name} will be removed. This cannot be undone.',
      confirmLabel: 'Delete supplier',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(suppliersRepositoryProvider).delete(widget.id);
      ref.invalidate(suppliersListProvider);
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

    return Scaffold(
      appBar: AppBar(title: const Text('Supplier')),
      body: AsyncValueView<Supplier>(
        value: ref.watch(supplierProvider(widget.id)),
        onRetry: () => ref.invalidate(supplierProvider(widget.id)),
        data: (supplier) => ListView(
          padding: const EdgeInsets.all(NtSpace.s4),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NtSpace.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplier.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: NtSpace.s4),
                    _Row('Code', supplier.code),
                    _Row('Email', supplier.email),
                    _Row('Phone', supplier.phone),
                    _Row('Address', supplier.address),
                    _Row('Tax number', supplier.taxNumber),
                    _Row('Payment terms', supplier.termsLabel),
                    _Row('Currency', supplier.currency),
                    _Row('Status', supplier.isActive ? 'Active' : 'Inactive'),
                    _Row('Added', Dates.formatTimestamp(supplier.createdAt)),
                    _Row(
                      'Last changed',
                      Dates.formatTimestamp(supplier.updatedAt),
                    ),
                  ],
                ),
              ),
            ),
            if (canWrite) ...[
              const SizedBox(height: NtSpace.s4),
              PrimaryButton(
                label: 'Edit supplier',
                onPressed: _deleting
                    ? null
                    : () => context.push(
                        '/contacts/suppliers/${supplier.id}/edit',
                      ),
              ),
              const SizedBox(height: NtSpace.s3),
              _DeleteButton(
                label: 'Delete supplier',
                busy: _deleting,
                onPressed: () => _delete(supplier),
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
