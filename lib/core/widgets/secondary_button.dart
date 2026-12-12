import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Outlined button for Cancel and other non-primary actions.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: NtSize.controlHeight,
      child: OutlinedButton(onPressed: onPressed, child: Text(label)),
    );
  }
}
