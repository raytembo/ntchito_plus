import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Sizes that are not in tokens.dart. Kept here so widgets never hard-code them.
class NtSize {
  NtSize._();

  static const double controlHeight =
      44; // buttons and inputs, also min tap target
  static const double border = 1;
  static const double focusBorder = 2;
}

/// Page transitions that do nothing, used when the system asks for reduced motion.
class NtPageTransitions {
  NtPageTransitions._();

  static const none = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _NoTransition(),
      TargetPlatform.iOS: _NoTransition(),
    },
  );
}

class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

/// Light and dark themes built from tokens.dart (DESIGN section 13.2).
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  // Tabular figures keep columns of amounts aligned. No letter spacing.
  static TextStyle _style(double size, FontWeight weight, double height) =>
      TextStyle(
        fontFamily: NtFont.family,
        fontFamilyFallback: NtFont.fallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? NtColors.surfaceDark : NtColors.white;
    final onSurface = isDark ? NtColors.white : NtColors.ink;
    final line = isDark ? NtColors.surfaceDark2 : NtColors.border;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: NtColors.orange,
      onPrimary: NtColors.white,
      secondary: onSurface,
      onSecondary: surface,
      error: NtColors.modRose,
      onError: NtColors.white,
      surface: surface,
      onSurface: onSurface,
      outline: NtColors.borderStrong,
      outlineVariant: line,
      surfaceContainerHighest: isDark ? NtColors.surfaceDark2 : NtColors.canvas,
    );

    final textTheme = TextTheme(
      displayLarge: _style(NtFont.hero, NtFont.bold, NtFont.lineHeading),
      displayMedium: _style(NtFont.display, NtFont.bold, NtFont.lineHeading),
      headlineMedium: _style(
        NtFont.heading,
        NtFont.semibold,
        NtFont.lineHeading,
      ),
      headlineSmall: _style(
        NtFont.heading,
        NtFont.semibold,
        NtFont.lineHeading,
      ),
      titleLarge: _style(NtFont.title, NtFont.semibold, NtFont.lineHeading),
      titleMedium: _style(NtFont.body, NtFont.medium, NtFont.lineBody),
      titleSmall: _style(NtFont.bodySm, NtFont.medium, NtFont.lineBody),
      bodyLarge: _style(NtFont.body, NtFont.regular, NtFont.lineBody),
      bodyMedium: _style(NtFont.bodySm, NtFont.regular, NtFont.lineBody),
      bodySmall: _style(NtFont.caption, NtFont.regular, NtFont.lineBody),
      labelLarge: _style(NtFont.body, NtFont.semibold, NtFont.lineBody),
      labelMedium: _style(NtFont.bodySm, NtFont.medium, NtFont.lineBody),
      labelSmall: _style(NtFont.caption, NtFont.medium, NtFont.lineBody),
    ).apply(bodyColor: onSurface, displayColor: onSurface);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(NtRadius.sm),
    );
    final buttonText = _style(NtFont.body, NtFont.semibold, NtFont.lineBody);
    const buttonPadding = EdgeInsets.symmetric(horizontal: NtSpace.s4);
    // Visible keyboard focus on every button.
    BorderSide focusSide(Set<WidgetState> s, BorderSide normal) =>
        s.contains(WidgetState.focused)
        ? BorderSide(color: onSurface, width: NtSize.focusBorder)
        : normal;

    OutlineInputBorder inputBorder(Color color, double width) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(NtRadius.sm),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? NtColors.ink : NtColors.canvas,
      fontFamily: NtFont.family,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: line,
        thickness: NtSize.border,
        space: NtSize.border,
      ),
      // Borders, not shadows.
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NtRadius.md),
          side: BorderSide(color: line, width: NtSize.border),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        foregroundColor: onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: _style(
          NtFont.title,
          NtFont.semibold,
          NtFont.lineHeading,
        ).copyWith(color: onSurface),
        shape: Border(
          bottom: BorderSide(color: line, width: NtSize.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(NtSpace.s7 * 2, NtSize.controlHeight),
          ),
          padding: WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(buttonText),
          elevation: const WidgetStatePropertyAll(0),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? NtColors.muted
                : NtColors.white,
          ),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return line;
            if (s.contains(WidgetState.pressed)) return NtColors.orangePress;
            return NtColors.orange;
          }),
          side: WidgetStateProperty.resolveWith(
            (s) => focusSide(s, BorderSide.none),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(NtSpace.s7 * 2, NtSize.controlHeight),
          ),
          padding: WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(buttonText),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.disabled) ? NtColors.muted : onSurface,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => focusSide(
              s,
              const BorderSide(
                color: NtColors.borderStrong,
                width: NtSize.border,
              ),
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? NtColors.surfaceDark2 : NtColors.white,
        constraints: const BoxConstraints(minHeight: NtSize.controlHeight),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NtSpace.s4,
          vertical: NtSpace.s2,
        ),
        hintStyle: _style(
          NtFont.body,
          NtFont.regular,
          NtFont.lineBody,
        ).copyWith(color: NtColors.muted),
        border: inputBorder(NtColors.border, NtSize.border),
        enabledBorder: isDark
            ? OutlineInputBorder(
                borderRadius: BorderRadius.circular(NtRadius.sm),
                borderSide: BorderSide.none,
              )
            : inputBorder(NtColors.border, NtSize.border),
        focusedBorder: inputBorder(NtColors.orange, NtSize.focusBorder),
        errorBorder: inputBorder(NtColors.modRose, NtSize.border),
        focusedErrorBorder: inputBorder(NtColors.modRose, NtSize.focusBorder),
        errorStyle: _style(
          NtFont.bodySm,
          NtFont.regular,
          NtFont.lineBody,
        ).copyWith(color: NtColors.modRose),
      ),
      listTileTheme: const ListTileThemeData(minTileHeight: 56),
      // Sub-tabs use ink, so the orange stays for the one main action.
      tabBarTheme: TabBarThemeData(
        labelColor: onSurface,
        unselectedLabelColor: NtColors.muted,
        indicatorColor: onSurface,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: _style(NtFont.body, NtFont.semibold, NtFont.lineBody),
        unselectedLabelStyle: _style(
          NtFont.body,
          NtFont.medium,
          NtFont.lineBody,
        ),
      ),
      // The + button is the screen's one orange. Borders, not shadows.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: NtColors.orange,
        foregroundColor: NtColors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NtRadius.md),
        ),
      ),
      // Bottom tabs: orange icon on an orangeTint pill when selected.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark
            ? NtColors.orange.withValues(alpha: 0.2)
            : NtColors.orangeTint,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? NtColors.orange
                : NtColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((s) {
          final selected = s.contains(WidgetState.selected);
          return _style(
            NtFont.caption,
            selected ? NtFont.semibold : NtFont.regular,
            NtFont.lineBody,
          ).copyWith(color: selected ? onSurface : NtColors.muted);
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NtRadius.lg),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(NtRadius.lg),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NtRadius.sm),
        ),
        side: BorderSide(color: line, width: NtSize.border),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NtColors.ink2,
        contentTextStyle: _style(
          NtFont.bodySm,
          NtFont.regular,
          NtFont.lineBody,
        ).copyWith(color: NtColors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NtRadius.sm),
        ),
      ),
    );
  }
}
