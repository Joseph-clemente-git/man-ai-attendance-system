import 'package:flutter/material.dart';

/// Colors sampled from the Man-ai Elementary School seal.
class ManaiColors {
  ManaiColors._();

  /// Deep blue of the outer ring and lettering.
  static const Color blue = Color(0xFF1B3C8F);

  /// Red of the torch flame.
  static const Color flameRed = Color(0xFFD42E12);

  /// Golden yellow of the rays behind the torch.
  static const Color gold = Color(0xFFF5C518);

  /// Green of the laurel leaves.
  static const Color laurel = Color(0xFF2E7D32);

  static const Color surfaceTint = Color(0xFFF4F6FC);

  /// Muted body text — softer than pure black, still high-contrast.
  static const Color ink = Color(0xFF1C2333);
  static const Color inkMuted = Color(0xFF5B6472);
  static const Color border = Color(0xFFD8DEEA);
}

/// Font sizes are deliberately a notch larger than Material defaults — the
/// primary users are teachers, not necessarily comfortable with small UI
/// text, often glancing at the screen from arm's length while scanning.
ThemeData buildManaiTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ManaiColors.blue,
    primary: ManaiColors.blue,
    secondary: ManaiColors.flameRed,
    tertiary: ManaiColors.gold,
    surface: Colors.white,
  );

  const textColor = ManaiColors.ink;

  final textTheme = TextTheme(
    displaySmall: const TextStyle(
        fontSize: 34, fontWeight: FontWeight.bold, color: textColor),
    headlineMedium: const TextStyle(
        fontSize: 28, fontWeight: FontWeight.bold, color: textColor),
    headlineSmall: const TextStyle(
        fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
    titleLarge: const TextStyle(
        fontSize: 21, fontWeight: FontWeight.bold, color: textColor),
    titleMedium: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: textColor,
        height: 1.3),
    titleSmall: const TextStyle(
        fontSize: 15, fontWeight: FontWeight.w600, color: textColor),
    bodyLarge: const TextStyle(fontSize: 17, color: textColor, height: 1.4),
    bodyMedium: const TextStyle(fontSize: 15, color: textColor, height: 1.4),
    bodySmall: const TextStyle(
        fontSize: 13, color: ManaiColors.inkMuted, height: 1.35),
    labelLarge: const TextStyle(
        fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.2),
    labelMedium: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );

  OutlineInputBorder border(Color color, [double width = 1.4]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ManaiColors.surfaceTint,
    visualDensity: VisualDensity.comfortable,
    splashFactory: InkRipple.splashFactory,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: ManaiColors.blue,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 2,
      titleTextStyle: const TextStyle(
          fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
      iconTheme: const IconThemeData(color: Colors.white, size: 26),
      actionsIconTheme: const IconThemeData(color: Colors.white, size: 26),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ManaiColors.blue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: ManaiColors.blue.withValues(alpha: 0.35),
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ManaiColors.blue,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: const BorderSide(color: ManaiColors.blue, width: 1.4),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ManaiColors.blue,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 1.5,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: ManaiColors.blue.withValues(alpha: 0.15),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ManaiColors.border, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(
          color: ManaiColors.inkMuted, fontWeight: FontWeight.w500),
      floatingLabelStyle:
          const TextStyle(color: ManaiColors.blue, fontWeight: FontWeight.w700),
      hintStyle: TextStyle(color: ManaiColors.inkMuted.withValues(alpha: 0.7)),
      helperStyle: const TextStyle(color: ManaiColors.inkMuted, fontSize: 12.5),
      errorStyle: const TextStyle(
          color: ManaiColors.flameRed, fontWeight: FontWeight.w600),
      prefixIconColor: ManaiColors.blue,
      suffixIconColor: ManaiColors.inkMuted,
      border: border(ManaiColors.border),
      enabledBorder: border(ManaiColors.border),
      focusedBorder: border(ManaiColors.blue, 2),
      errorBorder: border(ManaiColors.flameRed, 1.6),
      focusedErrorBorder: border(ManaiColors.flameRed, 2),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: ManaiColors.border, width: 1.6),
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? ManaiColors.blue
              : Colors.transparent),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      // AlertDialog shrink-wraps to its content's intrinsic width by
      // default; the default 40px side inset leaves very little room for
      // forms. Trim the inset so dialogs get noticeably more width to work
      // with (see the SizedBox(width: double.maxFinite) wrapper used by
      // multi-field dialogs like the student form).
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      titleTextStyle: const TextStyle(
          fontSize: 20, fontWeight: FontWeight.bold, color: textColor),
      contentTextStyle:
          const TextStyle(fontSize: 15.5, color: textColor, height: 1.45),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ManaiColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: ManaiColors.blue,
      minVerticalPadding: 10,
      titleTextStyle: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w600, color: textColor),
      subtitleTextStyle:
          TextStyle(fontSize: 13.5, color: ManaiColors.inkMuted, height: 1.35),
    ),
    dividerTheme: const DividerThemeData(
      color: ManaiColors.border,
      thickness: 1,
      space: 24,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: ManaiColors.flameRed,
      foregroundColor: Colors.white,
      elevation: 3,
      extendedTextStyle:
          const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ManaiColors.blue,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: ManaiColors.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: const TextStyle(color: Colors.white, fontSize: 12.5),
    ),
  );
}
