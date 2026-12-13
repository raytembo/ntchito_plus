import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session/session.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/empty_state.dart';
import 'member.dart';
import 'members_providers.dart';

/// Who belongs to the organization, with role and status. Owners and admins only.
class MembersPage extends ConsumerWidget {
  const MembersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(canAdminProvider)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Members')),
        body: const EmptyState(
          message: 'Only owners and admins can manage members.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Members')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add member',
        onPressed: () => context.push('/more/members/new'),
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView<List<Member>>(
        value: ref.watch(membersProvider),
        onRetry: () => ref.invalidate(membersProvider),
        isEmpty: (members) => members.isEmpty,
        emptyMessage: 'No members yet.',
        data: (members) => RefreshIndicator(
          onRefresh: () async {
            await ref.refresh(membersProvider.future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final member = members[index];
              return ListTile(
                isThreeLine: true,
                title: Text(member.fullName.isEmpty ? member.email : member.fullName),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.email),
                    Text('${memberRoleLabel(member.role)} · ${member.statusLabel}'),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
