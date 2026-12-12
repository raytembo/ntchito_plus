import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Rose outlined button for Delete. Never orange: orange is for the main action.
class DeleteButton extends StatelessWidget {
  const DeleteButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return SizedBox(
      height: NtSize.controlHeight,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: error,
          side: BorderSide(color: error),
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? SizedBox(
                width: NtSpace.s4,
                height: NtSpace.s4,
                child: CircularProgressIndicator(
                  strokeWidth: NtSize.focusBorder,
                  color: error,
                ),
              )
            : Text(label),
      ),
    );
  }
}
