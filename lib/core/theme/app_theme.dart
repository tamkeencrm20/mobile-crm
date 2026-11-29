import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// The app's look, matching the website closely enough that the two read as
/// one product: same palette, same face, same weights.
///
/// Sizes are deliberately a shade larger than the web's. A phone is held
/// further from the eye than a monitor is, in worse light, often one-handed
/// on the way to a meeting — the web's 10.5pt body would be read squinting.
abstract final class AppTheme {
  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: Brand.primary,
      primary: Brand.primary,
      onPrimary: Colors.white,
      surface: Brand.surface,
      onSurface: Brand.ink,
      error: Brand.danger,
    );

    final base = ThemeData(colorScheme: scheme, useMaterial3: true);

    TextStyle style(double size, double weight, {Color? color, double? height}) => TextStyle(
          fontFamily: 'Cairo',
          fontSize: size,
          fontVariations: wght(weight),
          color: color ?? Brand.ink,
          height: height,
        );

    return base.copyWith(
      scaffoldBackgroundColor: Brand.canvas,

      textTheme: base.textTheme.copyWith(
        headlineLarge: style(24, 700, color: Brand.primary),
        headlineMedium: style(20, 700, color: Brand.primary),
        titleLarge: style(17, 600),
        titleMedium: style(15, 600),
        bodyLarge: style(15, 400, height: 1.5),
        bodyMedium: style(14, 400, height: 1.5),
        bodySmall: style(12.5, 400, color: Brand.inkMuted, height: 1.45),
        labelLarge: style(14, 600),
        labelMedium: style(12.5, 500, color: Brand.inkMuted),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Brand.surface,
        foregroundColor: Brand.ink,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: style(17, 700),
      ),

      cardTheme: CardThemeData(
        color: Brand.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Brand.line),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Brand.surface,
        // 14 vertical on a 15pt field clears the 48dp minimum touch target
        // comfortably; the web's tighter padding is fine for a mouse and
        // frustrating for a thumb.
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: style(14, 400, color: Brand.inkMuted),
        labelStyle: style(13, 500, color: Brand.inkMuted),
        border: _border(Brand.line),
        enabledBorder: _border(Brand.line),
        focusedBorder: _border(Brand.primary, width: 1.6),
        errorBorder: _border(Brand.danger),
        focusedErrorBorder: _border(Brand.danger, width: 1.6),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Brand.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: style(15, 600, color: Colors.white),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Brand.primary,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: Brand.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: style(15, 600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Brand.primary,
          textStyle: style(14, 600),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Brand.ink,
        contentTextStyle: style(14, 500, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Brand.surface,
        indicatorColor: Brand.shade100,
        labelTextStyle: WidgetStatePropertyAll(style(12, 600)),
        height: 64,
      ),

      dividerTheme: const DividerThemeData(color: Brand.line, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: Brand.primary),
    );
  }

  static OutlineInputBorder _border(Color color, {double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
}
