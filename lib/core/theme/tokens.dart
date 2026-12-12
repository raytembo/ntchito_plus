// lib/core/theme/tokens.dart
//
// Ntchito Plus design tokens for Flutter.
// This is a 1:1 copy of tokens.css. Keep the two files in step: if one changes, change the other
// in the same commit. This is the ONLY file in the app that may contain hex colours,
// font names, radii or spacing numbers.
//
// The text sizes and weights come from DESIGN_SYSTEM.md section 3 (they are not in tokens.css).

import 'package:material_ui/material_ui.dart';

/// Colours. CSS name -> Dart name:  --nt-orange -> orange,  --nt-surface-dark-2 -> surfaceDark2,
/// --nt-mod-sage -> modSage, and so on.
class NtColors {
  NtColors._();

  // Brand
  static const orange = Color(0xFFF15A24);
  static const orangePress = Color(0xFFD94A16);
  static const orangeTint = Color(0xFFFDEBE4);

  // Dark
  static const ink = Color(0xFF0D0D0F);
  static const ink2 = Color(0xFF1B1B1B);
  static const surfaceDark = Color(0xFF1F1F24);
  static const surfaceDark2 = Color(0xFF2C2C33);

  // Light
  static const canvas = Color(0xFFF3F4F7);
  static const white = Color(0xFFFFFFFF);

  // Lines and secondary text
  static const border = Color(0xFFE3E5EA);
  static const borderStrong = Color(0xFFC9CCD3);
  static const muted = Color(0xFF6F6F78);

  // Presentation backdrops only. Not used in the app UI.
  static const sand = Color(0xFFE9E6DF);

  // Module palette: muted on purpose. Never place beside orange as an equal.
  static const modSlate = Color(0xFF5B6B8C);
  static const modSage = Color(0xFF7A9E7E);
  static const modClay = Color(0xFFC58B5C);
  static const modPlum = Color(0xFF7C6BB0);
  static const modTeal = Color(0xFF4F8FA8);
  static const modRose = Color(0xFFB05B6A);
  static const modGrey = Color(0xFF8A8F99);
}

/// Corner radii. --nt-r-sm, --nt-r-md, --nt-r-lg, --nt-r-icon.
class NtRadius {
  NtRadius._();

  static const double sm = 8; // inputs, buttons, chips
  static const double md = 12; // cards
  static const double lg = 20; // modals, login panel
  static const double pill = 999; // pills, avatars (DESIGN_SYSTEM.md section 4)
  static const double iconFraction = 0.22; // app icon corner = 22% of its side
}

/// Spacing on a 4-point grid. --nt-s1 ... --nt-s7.
class NtSpace {
  NtSpace._();

  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 24; // card padding
  static const double s6 = 32;
  static const double s7 = 48;
}

/// Typography. --nt-font is "Inter", Helvetica, Arial, sans-serif.
class NtFont {
  NtFont._();

  static const family =
      'Inter'; // bundled in assets/fonts, declared in pubspec.yaml
  static const fallback = ['Helvetica', 'Arial'];

  // Sizes (DESIGN_SYSTEM.md section 3)
  static const double caption = 12;
  static const double bodySm = 14;
  static const double body = 16;
  static const double title = 20;
  static const double heading = 24;
  static const double display = 32;
  static const double hero = 48;

  // Weights
  static const regular = FontWeight.w400; // body
  static const medium = FontWeight.w500; // labels
  static const semibold = FontWeight.w600; // headings and buttons
  static const bold = FontWeight.w700; // big numbers

  // Line heights (multipliers)
  static const double lineBody = 1.5;
  static const double lineHeading = 1.2;
}
