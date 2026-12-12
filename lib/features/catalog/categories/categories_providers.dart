import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/session/session.dart';
import '../../../core/widgets/choice_field.dart';
import 'categories_repository.dart';
import 'category.dart';

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(apiClientProvider)),
);

/// All categories of the current organization. Reloads when the organization
/// changes. Call ref.invalidate(categoriesProvider) after create, edit or delete.
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final organizationId = ref.watch(
    currentOrganizationProvider.select((o) => o?.id),
  );
  if (organizationId == null) return [];
  return ref.watch(categoriesRepositoryProvider).list();
});

/// The same list as drop-down options.
final categoryChoicesProvider = Provider<AsyncValue<List<Choice>>>(
  (ref) => ref
      .watch(categoriesProvider)
      .whenData((list) => [for (final c in list) Choice(c.id, c.name)]),
);
