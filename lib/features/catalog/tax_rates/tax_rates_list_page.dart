import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/form_utils.dart';
import '../../../core/session/session.dart';
import '../../../core/widgets/async_value_view.dart';
import 'tax_rate.dart';
import 'tax_rates_providers.dart';

/// Tax rates. Tapping a rate opens it for editing (people who can write only).
class TaxRatesListPage extends ConsumerWidget {
  const TaxRatesListPage({super.key});

  static String _subtitle(TaxRate rate) => [
    '${numberText(rate.rate)}%',
    if (rate.isDefault) 'Default',
    if (!rate.isActive) 'Inactive',
  ].join(' · ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(taxRatesProvider);
    final canWrite = ref.watch(canWriteProvider);
    // The empty state has its own Add button, so the + button steps aside.
    final isEmpty = list is AsyncData<List<TaxRate>> && list.value.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Tax rates')),
      floatingActionButton: canWrite && !isEmpty
          ? FloatingActionButton(
              tooltip: 'Add tax rate',
              onPressed: () => context.push('/more/tax-rates/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: AsyncValueView<List<TaxRate>>(
        value: list,
        onRetry: () => ref.invalidate(taxRatesProvider),
        isEmpty: (rates) => rates.isEmpty,
        emptyMessage: 'No tax rates yet. Add your first tax rate.',
        emptyActionLabel: canWrite ? 'Add tax rate' : null,
        onEmptyAction: () => context.push('/more/tax-rates/new'),
        data: (rates) => RefreshIndicator(
          onRefresh: () async {
            await ref.refresh(taxRatesProvider.future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: rates.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final rate = rates[index];
              return ListTile(
                title: Text(rate.name),
                subtitle: Text(_subtitle(rate)),
                trailing: canWrite ? const Icon(Icons.chevron_right) : null,
                onTap: canWrite
                    ? () => context.push('/more/tax-rates/edit', extra: rate)
                    : null,
              );
            },
          ),
        ),
      ),
    );
  }
}
