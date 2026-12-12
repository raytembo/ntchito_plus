import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../auth/auth_controller.dart';

/// PLACEHOLDER. Step 8 builds the real home with stat cards.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = userOf(ref.watch(authControllerProvider));
    final organization = ref.watch(currentOrganizationProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(NtSpace.s5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                user == null ? 'Welcome' : 'Welcome, ${user.fullName}',
                style: text.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (organization != null) ...[
                const SizedBox(height: NtSpace.s2),
                Text(
                  '${organization.name} (${organization.roleLabel})',
                  style: text.bodyLarge?.copyWith(color: NtColors.muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
