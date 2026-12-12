import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'secondary_button.dart';

/// Error message in plain words, with a Retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NtSpace.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: scheme.error, size: NtSpace.s6),
            const SizedBox(height: NtSpace.s3),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: scheme.error),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: NtSpace.s4),
              SecondaryButton(
                label: 'Retry',
                onPressed: onRetry,
                fullWidth: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
