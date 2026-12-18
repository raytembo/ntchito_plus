import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Secondary text colour (labels, captions, hints).
/// NtColors.muted is readable on light backgrounds (4.98:1 on white) but not on
/// dark ones (3.30:1 on surfaceDark), so dark mode uses the main text colour at
/// 70% instead (about 8:1).
Color mutedOf(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? theme.colorScheme.onSurface.withValues(alpha: 0.7)
      : NtColors.muted;
}

/// Colour of error TEXT. Rose is readable on light backgrounds (4.61:1) but not
/// on dark ones (3.56:1 on surfaceDark), so dark mode writes the words in the
/// main text colour. The error icon stays rose, so the error is still marked
/// by an icon and words, never by colour alone.
Color errorTextOf(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark
      ? theme.colorScheme.onSurface
      : theme.colorScheme.error;
}
