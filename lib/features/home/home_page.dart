import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/format.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/inline_error.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/widgets/status_badge.dart';
import '../auth/auth_controller.dart';
import '../customers/customers_providers.dart';
import '../sales/invoices/invoice.dart';
import '../sales/invoices/invoices_providers.dart';
import '../../core/theme/colors.dart';

/// Home: a greeting with the organization name, quick actions for people who
/// can write, and the latest 5 invoices. There are no dashboard endpoints, so
/// it only uses the invoice list. Pull down to refresh.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organization = ref.watch(currentOrganizationProvider);
    final user = userOf(ref.watch(authControllerProvider));
    final canWrite = ref.watch(canWriteProvider);
    final recent = ref.watch(recentInvoicesProvider);
    final names = ref.watch(customerNamesProvider);
    final text = Theme.of(context).textTheme;
    final firstName = user?.fullName.trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      appBar: AppBar(
        title: Text(organization?.name ?? 'Home', overflow: TextOverflow.ellipsis),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(allCustomersProvider); // fresh customer names
          await ref.refresh(recentInvoicesProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(NtSpace.s4),
          children: [
            Text(
              firstName == null || firstName.isEmpty ? 'Welcome' : 'Hello, $firstName',
              style: text.headlineMedium,
            ),
            if (organization != null)
              Text(
                '${organization.name} · ${organization.roleLabel}',
                style: text.bodyLarge?.copyWith(color: mutedOf(context)),
              ),
            if (canWrite) ...[
              const SizedBox(height: NtSpace.s5),
              // These screens live in other tabs, so go (not push) switches tab.
              PrimaryButton(
                label: 'New invoice',
                onPressed: () => context.go('/sales/new'),
              ),
              const SizedBox(height: NtSpace.s3),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Record payment',
                      onPressed: () => context.go('/sales/payments/new'),
                    ),
                  ),
                  const SizedBox(width: NtSpace.s3),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Adjust stock',
                      onPressed: () => context.go('/stock/adjust'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: NtSpace.s5),
            Text('Recent invoices', style: text.titleLarge),
            const SizedBox(height: NtSpace.s3),
            recent.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(NtSpace.s5),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => InlineError(
                message: friendlyError(error),
                onRetry: () => ref.invalidate(recentInvoicesProvider),
              ),
              data: (invoices) => invoices.isEmpty
                  ? _NoInvoices(canWrite: canWrite)
                  : Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final invoice in invoices) ...[
                            _RecentTile(
                              invoice: invoice,
                              customerName: customerNameFor(names, invoice.customerId),
                            ),
                            const Divider(),
                          ],
                          ListTile(
                            title: const Text('See all invoices'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.go('/sales'),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoInvoices extends StatelessWidget {
  const _NoInvoices({required this.canWrite});

  final bool canWrite;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Text(
          canWrite
              ? 'No invoices yet. Tap New invoice to create your first one.'
              : 'No invoices yet.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: mutedOf(context),
          ),
        ),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.invoice, required this.customerName});

  final Invoice invoice;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      isThreeLine: true,
      title: Text(invoice.number ?? 'Draft'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(customerName),
          Text('Total ${Money.format(invoice.total, invoice.currency)}'),
        ],
      ),
      trailing: StatusBadge(status: invoice.status),
      onTap: () => context.go('/sales/${invoice.id}'),
    );
  }
}
