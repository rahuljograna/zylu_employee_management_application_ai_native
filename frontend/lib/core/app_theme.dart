import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  /// Zylu brand green used as the Material 3 seed.
  static const Color brand = Color(0xFF0E7A4A);

  /// The green used to mark long-serving, active employees.
  static const Color highlight = Color(0xFF2E7D32);
  static const Color highlightSurface = Color(0xFFE8F5EC);
  static const Color highlightSurfaceDark = Color(0xFF12301F);
  static const Color highlightText = Color(0xFF1B5E20);
  static const Color inactive = Color(0xFF6B7280);
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      brightness: brightness,
    );
    final isLight = brightness == Brightness.light;
    final inputFill = isLight ? Colors.white : const Color(0xFF1A211D);
    final outline = scheme.outlineVariant;

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isLight ? const Color(0xFFF6F8F6) : const Color(0xFF0F1512),
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: inputFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: border(outline),
        enabledBorder: border(outline),
        focusedBorder: border(scheme.primary, 1.5),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 1.5),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: inputFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: BorderSide(color: outline),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: outline),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }
}
