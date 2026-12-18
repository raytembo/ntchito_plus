import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/nt_logo.dart';
import '../../core/widgets/secondary_button.dart';
import '../../core/theme/colors.dart';

/// Shared look of the sign-in and sign-up screens: always dark, logo,
/// tagline, then the form [children] inside a 20 px radius panel.
class AuthPanel extends StatelessWidget {
  const AuthPanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(NtSpace.s4),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: NtSpace.s7 * 9),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: NtColors.surfaceDark,
                        borderRadius: BorderRadius.circular(NtRadius.lg),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(NtSpace.s5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(child: NtLogo(width: 160, onDark: true)),
                            const SizedBox(height: NtSpace.s4),
                            Text(
                              'Run your whole business in one place',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            const SizedBox(height: NtSpace.s5),
                            ...children,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A label above a form field (sentence case, no floating label).
class AuthField extends StatelessWidget {
  const AuthField({super.key, required this.label, required this.field});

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

/// Server or network error shown above the button. Icon plus words, not colour alone.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message, this.onRetry});

  final String message;

  /// Only set for network errors.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(bottom: NtSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: error),
              const SizedBox(width: NtSpace.s2),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: errorTextOf(context),
                  ),
                ),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: NtSpace.s3),
            SecondaryButton(label: 'Retry', onPressed: onRetry),
          ],
        ],
      ),
    );
  }
}
