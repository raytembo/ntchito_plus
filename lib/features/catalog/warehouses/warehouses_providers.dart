import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/session/session.dart';
import '../../../core/widgets/choice_field.dart';
import 'warehouse.dart';
import 'warehouses_repository.dart';

final warehousesRepositoryProvider = Provider<WarehousesRepository>(
  (ref) => WarehousesRepository(ref.watch(apiClientProvider)),
);

/// All warehouses of the current organization. Reloads when the organization
/// changes. Call ref.invalidate(warehousesProvider) after create, edit or delete.
final warehousesProvider = FutureProvider<List<Warehouse>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(warehousesRepositoryProvider).list();
});

/// The same list as drop-down options, e.g. "LL1 Lilongwe depot" (Step 5 uses it).
final warehouseChoicesProvider = Provider<AsyncValue<List<Choice>>>(
  (ref) => ref
      .watch(warehousesProvider)
      .whenData(
        (list) => [for (final w in list) Choice(w.id, '${w.code} ${w.name}')],
      ),
);
