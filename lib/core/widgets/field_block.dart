import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A label above a form field, with a gap below. Sentence-case label, no
/// floating label, so every form looks the same.
class FieldBlock extends StatelessWidget {
  const FieldBlock({super.key, required this.label, required this.field});

  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: NtSpace.s1),
        field,
        const SizedBox(height: NtSpace.s4),
      ],
    );
  }
}
