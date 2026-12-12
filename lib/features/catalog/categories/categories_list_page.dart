import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/session.dart';
import '../../../core/widgets/async_value_view.dart';
import 'categories_providers.dart';
import 'category.dart';

/// Categories. Tapping one opens it for editing (people who can write only).
class CategoriesListPage extends ConsumerWidget {
  const CategoriesListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(categoriesProvider);
    final canWrite = ref.watch(canWriteProvider);
    // The empty state has its own Add button, so the + button steps aside.
    final isEmpty = list is AsyncData<List<Category>> && list.value.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: canWrite && !isEmpty
          ? FloatingActionButton(
              tooltip: 'Add category',
              onPressed: () => context.push('/more/categories/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: AsyncValueView<List<Category>>(
        value: list,
        onRetry: () => ref.invalidate(categoriesProvider),
        isEmpty: (categories) => categories.isEmpty,
        emptyMessage: 'No categories yet. Add your first category.',
        emptyActionLabel: canWrite ? 'Add category' : null,
        onEmptyAction: () => context.push('/more/categories/new'),
        data: (categories) {
          // The list has parent ids only, so look the names up here.
          final names = {for (final c in categories) c.id: c.name};
          return RefreshIndicator(
            onRefresh: () async {
              await ref.refresh(categoriesProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: categories.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final category = categories[index];
                final parent = names[category.parentId];
                return ListTile(
                  title: Text(category.name),
                  subtitle: parent == null ? null : Text('Inside $parent'),
                  trailing: canWrite ? const Icon(Icons.chevron_right) : null,
                  onTap: canWrite
                      ? () => context.push(
                          '/more/categories/edit',
                          extra: category,
                        )
                      : null,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
