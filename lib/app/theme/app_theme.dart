import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    background: const Color(0xFF0B0F14),
    surface: const Color(0xFF121821),
    primary: const Color(0xFF4C8DFF),
    textPrimary: const Color(0xFFE6EDF3),
    error: const Color(0xFFFF6B6B),
    market: MarketColors.dark,
  );

  static ThemeData light() => _build(
    brightness: Brightness.light,
    background: const Color(0xFFF7F9FC),
    surface: const Color(0xFFFFFFFF),
    primary: const Color(0xFF2563EB),
    textPrimary: const Color(0xFF0F172A),
    error: const Color(0xFFDC2626),
    market: MarketColors.light,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color primary,
    required Color textPrimary,
    required Color error,
    required MarketColors market,
  }) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          surface: surface,
          onSurface: textPrimary,
          onSurfaceVariant: market.textSecondary,
          surfaceContainerHigh: market.surfaceElevated,
          surfaceContainerHighest: market.surfaceElevated,
          outline: market.divider,
          outlineVariant: market.divider,
          error: error,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: [market],
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        height: 64,
      ),
      dividerTheme: DividerThemeData(
        color: market.divider,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: market.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: market.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: market.surfaceElevated,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: market.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: market.divider),
        ),
        errorStyle: TextStyle(color: market.warning),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: market.warning),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: market.warning, width: 2),
        ),
      ),
    );
  }
}
