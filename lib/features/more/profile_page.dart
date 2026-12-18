import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../auth/auth_controller.dart';
import '../../core/theme/colors.dart';

/// Read-only profile: who you are, and your role in the current organization.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = userOf(ref.watch(authControllerProvider));
    final organization = ref.watch(currentOrganizationProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          if (user != null) ...[
            Center(
              child: CircleAvatar(
                radius: NtSpace.s6,
                backgroundColor: scheme.onSurface,
                foregroundColor: scheme.surface,
                child: Text(
                  _initials(user.fullName),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: scheme.surface,
                  ),
                ),
              ),
            ),
            const SizedBox(height: NtSpace.s4),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NtSpace.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(label: 'Full name', value: user.fullName),
                    const SizedBox(height: NtSpace.s4),
                    _Field(label: 'Email', value: user.email),
                    if (user.phone != null && user.phone!.isNotEmpty) ...[
                      const SizedBox(height: NtSpace.s4),
                      _Field(label: 'Phone', value: user.phone!),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (organization != null) ...[
            const SizedBox(height: NtSpace.s4),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(NtSpace.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(label: 'Organization', value: organization.name),
                    const SizedBox(height: NtSpace.s4),
                    _Field(label: 'Your role', value: organization.roleLabel),
                    const SizedBox(height: NtSpace.s4),
                    _Field(label: 'Currency', value: organization.baseCurrency),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodyMedium?.copyWith(color: mutedOf(context))),
        Text(value, style: text.bodyLarge),
      ],
    );
  }
}
