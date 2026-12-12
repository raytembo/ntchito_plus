import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Small label above a big bold number. Set [highlight] for the screen's one
/// orange number.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: text.bodyMedium?.copyWith(color: NtColors.muted),
            ),
            const SizedBox(height: NtSpace.s2),
            Text(
              value,
              style: text.headlineMedium?.copyWith(
                fontWeight: NtFont.bold,
                color: highlight ? NtColors.orange : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
