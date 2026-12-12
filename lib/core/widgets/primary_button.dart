import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// The screen's single orange action. Pass [loading] while a request runs:
/// taps are ignored and a spinner shows, so the user cannot submit twice.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: NtSize.controlHeight,
      child: FilledButton(
        // Keep the orange look while loading, but swallow taps.
        onPressed: onPressed == null ? null : (loading ? () {} : onPressed),
        child: loading
            ? SizedBox(
                width: NtSpace.s4,
                height: NtSpace.s4,
                child: CircularProgressIndicator(
                  strokeWidth: NtSize.focusBorder,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              )
            : Text(label),
      ),
    );
  }
}
