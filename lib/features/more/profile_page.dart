import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../auth/auth_controller.dart';

/// Read-only profile: name, email and phone.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = userOf(ref.watch(authControllerProvider));
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(NtSpace.s4),
        children: [
          if (user != null)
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
        Text(label, style: text.bodyMedium?.copyWith(color: NtColors.muted)),
        Text(value, style: text.bodyLarge),
      ],
    );
  }
}
