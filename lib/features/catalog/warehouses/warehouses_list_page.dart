import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/session.dart';
import '../../../core/widgets/async_value_view.dart';
import 'warehouse.dart';
import 'warehouses_providers.dart';

/// Warehouses. Tapping one opens it for editing (people who can write only).
class WarehousesListPage extends ConsumerWidget {
  const WarehousesListPage({super.key});

  static String _subtitle(Warehouse w) => [
    w.code,
    if (w.address != null && w.address!.isNotEmpty) w.address!,
    if (w.isDefault) 'Default',
    if (!w.isActive) 'Inactive',
  ].join(' · ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(warehousesProvider);
    final canWrite = ref.watch(canWriteProvider);
    // The empty state has its own Add button, so the + button steps aside.
    final isEmpty = list is AsyncData<List<Warehouse>> && list.value.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Warehouses')),
      floatingActionButton: canWrite && !isEmpty
          ? FloatingActionButton(
              tooltip: 'Add warehouse',
              onPressed: () => context.push('/more/warehouses/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: AsyncValueView<List<Warehouse>>(
        value: list,
        onRetry: () => ref.invalidate(warehousesProvider),
        isEmpty: (warehouses) => warehouses.isEmpty,
        emptyMessage: 'No warehouses yet. Add your first warehouse.',
        emptyActionLabel: canWrite ? 'Add warehouse' : null,
        onEmptyAction: () => context.push('/more/warehouses/new'),
        data: (warehouses) => RefreshIndicator(
          onRefresh: () async {
            await ref.refresh(warehousesProvider.future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: warehouses.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final warehouse = warehouses[index];
              return ListTile(
                title: Text(warehouse.name),
                subtitle: Text(_subtitle(warehouse)),
                trailing: canWrite ? const Icon(Icons.chevron_right) : null,
                onTap: canWrite
                    ? () => context.push(
                        '/more/warehouses/edit',
                        extra: warehouse,
                      )
                    : null,
              );
            },
          ),
        ),
      ),
    );
  }
}
