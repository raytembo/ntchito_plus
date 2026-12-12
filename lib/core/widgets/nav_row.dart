import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A row in the More list. The active row has an orangeTint background and a
/// 3 px orange bar on the left (the design system's nav row).
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  /// Replaces the chevron, for example a spinner while a request runs.
  final Widget? trailing;

  static const double _bar = 3;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark
        ? NtColors.orange.withValues(alpha: 0.2)
        : NtColors.orangeTint;
    final text = Theme.of(context).textTheme.bodyLarge;

    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: active ? tint : null,
            border: Border(
              left: BorderSide(
                color: active ? NtColors.orange : Colors.transparent,
                width: _bar,
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: NtSpace.s7 + NtSpace.s2,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: NtSpace.s4),
              child: Row(
                children: [
                  Icon(icon),
                  const SizedBox(width: NtSpace.s3),
                  Expanded(
                    child: Text(
                      label,
                      style: active
                          ? text?.copyWith(fontWeight: NtFont.semibold)
                          : text,
                    ),
                  ),
                  trailing ?? const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
