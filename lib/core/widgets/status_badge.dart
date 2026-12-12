import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Pill for an invoice status. Colour plus a dot plus a word, never colour alone.
/// The text stays ink (or white in dark mode) so contrast is always readable.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  /// API value: draft, issued, partially_paid, paid or void.
  final String status;

  static const _labels = {
    'draft': 'Draft',
    'issued': 'Issued',
    'partially_paid': 'Partially paid',
    'paid': 'Paid',
    'void': 'Void',
  };

  static Color colorFor(String status) {
    switch (status) {
      case 'issued':
        return NtColors.modSlate;
      case 'partially_paid':
        return NtColors.modClay;
      case 'paid':
        return NtColors.modSage;
      case 'void':
        return NtColors.modRose;
      default:
        return NtColors.modGrey; // draft and anything unknown
    }
  }

  @override
  Widget build(BuildContext context) {
    final colour = colorFor(status);
    final label = _labels[status] ?? status.replaceAll('_', ' ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(NtRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: NtSpace.s3,
          vertical: NtSpace.s1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
              child: const SizedBox(width: NtSpace.s2, height: NtSpace.s2),
            ),
            const SizedBox(width: NtSpace.s2),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
