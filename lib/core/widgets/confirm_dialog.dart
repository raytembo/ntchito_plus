import 'package:material_ui/material_ui.dart';

import 'primary_button.dart';
import 'secondary_button.dart';

/// Yes/no confirmation. Returns true only when the user confirms.
/// Use [destructive] for Delete and Void: the confirm button is rose, not orange.
class ConfirmDialog {
  ConfirmDialog._();

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          SecondaryButton(
            label: 'Cancel',
            fullWidth: false,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          if (destructive)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(confirmLabel),
            )
          else
            PrimaryButton(
              label: confirmLabel,
              fullWidth: false,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
        ],
      ),
    );
    return result ?? false;
  }
}
