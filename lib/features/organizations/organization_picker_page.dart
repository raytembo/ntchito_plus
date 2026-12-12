import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/secondary_button.dart';
import '../auth/auth_controller.dart';
import 'my_organization.dart';

/// Choose which organization to work in. Shown after sign-in when the
/// remembered organization is missing, and from More > Switch organization.
class OrganizationPickerPage extends ConsumerWidget {
  const OrganizationPickerPage({super.key});

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    MyOrganization organization,
  ) async {
    await ref
        .read(authControllerProvider.notifier)
        .selectOrganization(organization);
    if (context.mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = accountOf(ref.watch(authControllerProvider));
    final organizations = account?.organizations ?? const <MyOrganization>[];
    final currentId = ref.watch(currentOrganizationProvider)?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose organization')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          for (final organization in organizations) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                title: Text(organization.name),
                subtitle: Text(organization.roleLabel),
                // The active item gets the screen's one orange.
                trailing: organization.id == currentId
                    ? const Icon(Icons.check_circle, color: NtColors.orange)
                    : const Icon(Icons.chevron_right),
                onTap: () => _choose(context, ref, organization),
              ),
            ),
            const SizedBox(height: NtSpace.s3),
          ],
          const SizedBox(height: NtSpace.s3),
          SecondaryButton(
            label: 'Create organization',
            onPressed: () => context.push('/organizations/new'),
          ),
          if (currentId == null) ...[
            const SizedBox(height: NtSpace.s3),
            SecondaryButton(
              label: 'Sign out',
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
            ),
          ],
        ],
      ),
    );
  }
}
