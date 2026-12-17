import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

/// Warm, editorial color system with a deep near-black ink layer.
class AppTheme {
  // Base warm neutral palette (light mode surfaces)
  static const Color _linen50 = Color(0xFFFDFBF7);
  static const Color _linen100 = Color(0xFFF5F0E8);
  static const Color _linen200 = Color(0xFFE8E0D0);
  static const Color _linen300 = Color(0xFFD4C8B8);

  // Deep warm ink palette (text / icons)
  static const Color _ink900 = Color(0xFF1C1A17);
  static const Color _ink500 = Color(0xFF6B6359);

  // Dark mode surfaces (deep charcoal with warm undertones)
  static const Color _charcoal950 = Color(0xFF141311);
  static const Color _charcoal900 = Color(0xFF1C1A17);
  static const Color _charcoal800 = Color(0xFF2A2723);
  static const Color _charcoal700 = Color(0xFF3A3632);

  // Dark mode text (warm white scale)
  static const Color _warmWhite50 = Color(0xFFFDFBF7);
  static const Color _warmWhite200 = Color(0xFFE8E0D0);

  // Accent: Deep Teal (Focus Engine edition)
  static const Color _teal100 = Color(0xFFCCFBF1);
  static const Color _teal400 = Color(0xFF2DD4BF);
  static const Color _teal600 = Color(0xFF0D9488);
  static const Color _teal800 = Color(0xFF115E59);

  // Accent: Refined Brass/Amber (Islamic Hub edition)
  static const Color _brass100 = Color(0xFFF9EBCB);
  static const Color _brass300 = Color(0xFFEDC067);
  static const Color _brass600 = Color(0xFFB8860B);
  static const Color _brass800 = Color(0xFF6B4F10);

  // Semantic colors
  static const Color _error = Color(0xFFDC2626);
  static const Color _errorContainer = Color(0xFFFEE2E2);

  // Radius scale
  static const double _radiusSmall = 8.0;
  static const double _radiusMedium = 12.0;
  static const double _radiusLarge = 16.0;
  static const double _radiusXLarge = 24.0;

  // Elevation scale
  static const double _elevationLevel0 = 0;
  static const double _elevationLevel1 = 1;
  static const double _elevationLevel3 = 8;
  static const double _elevationLevel4 = 16;

  // Light theme
  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        surface: _linen50,
        surfaceContainerLow: _linen100,
        surfaceContainer: _linen100,
        surfaceContainerHigh: _linen200,
        surfaceContainerHighest: _linen300,
        onSurface: _ink900,
        onSurfaceVariant: _ink500,
        primary: _teal600,
        onPrimary: _linen50,
        primaryContainer: _teal100,
        onPrimaryContainer: _teal800,
        secondary: _brass600,
        onSecondary: _linen50,
        secondaryContainer: _brass100,
        onSecondaryContainer: _brass800,
        error: _error,
        onError: _linen50,
        errorContainer: _errorContainer,
        onErrorContainer: _error,
        outline: _ink500.withValues(alpha: 0.3),
        outlineVariant: _ink500.withValues(alpha: 0.12),
        shadow: _ink900,
        scrim: _ink900,
        inverseSurface: _ink900,
        onInverseSurface: _linen50,
        inversePrimary: _teal400,
        surfaceTint: Colors.transparent,
      );

  // Dark theme
  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        surface: _charcoal950,
        surfaceContainerLow: _charcoal900,
        surfaceContainer: _charcoal900,
        surfaceContainerHigh: _charcoal800,
        surfaceContainerHighest: _charcoal700,
        onSurface: _warmWhite50,
        onSurfaceVariant: _warmWhite200,
        primary: _teal400,
        onPrimary: _charcoal950,
        primaryContainer: _teal800,
        onPrimaryContainer: _warmWhite50,
        secondary: _brass300,
        onSecondary: _charcoal950,
        secondaryContainer: _brass800,
        onSecondaryContainer: _warmWhite50,
        error: _error,
        onError: _charcoal950,
        errorContainer: _errorContainer,
        onErrorContainer: _error,
        outline: _warmWhite200.withValues(alpha: 0.3),
        outlineVariant: _warmWhite200.withValues(alpha: 0.12),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: _linen50,
        onInverseSurface: _ink900,
        inversePrimary: _teal600,
        surfaceTint: Colors.transparent,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color surface,
    required Color surfaceContainerLow,
    required Color surfaceContainer,
    required Color surfaceContainerHigh,
    required Color surfaceContainerHighest,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color primary,
    required Color onPrimary,
    required Color primaryContainer,
    required Color onPrimaryContainer,
    required Color secondary,
    required Color onSecondary,
    required Color secondaryContainer,
    required Color onSecondaryContainer,
    required Color error,
    required Color onError,
    required Color errorContainer,
    required Color onErrorContainer,
    required Color outline,
    required Color outlineVariant,
    required Color shadow,
    required Color scrim,
    required Color inverseSurface,
    required Color onInverseSurface,
    required Color inversePrimary,
    required Color surfaceTint,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      tertiary: secondary,
      onTertiary: onSecondary,
      tertiaryContainer: secondaryContainer,
      onTertiaryContainer: onSecondaryContainer,
      error: error,
      onError: onError,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerLow: surfaceContainerLow,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh,
      surfaceContainerHighest: surfaceContainerHighest,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: shadow,
      scrim: scrim,
      inverseSurface: inverseSurface,
      onInverseSurface: onInverseSurface,
      inversePrimary: inversePrimary,
      surfaceTint: surfaceTint,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      canvasColor: surface,
      scaffoldBackgroundColor: surface,
      textTheme: _textTheme(colorScheme),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: surface,
        foregroundColor: onSurface,
        titleTextStyle: _textTheme(colorScheme).titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
        toolbarTextStyle: _textTheme(colorScheme).bodyMedium,
      ),
      cardTheme: CardThemeData(
        elevation: _elevationLevel0,
        color: surfaceContainer,
        shadowColor: shadow.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusLarge),
          side: BorderSide(
            color: outlineVariant,
            width: 0.5,
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: _elevationLevel0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radiusMedium),
          ),
          textStyle: _textTheme(colorScheme).labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
          backgroundColor: primary,
          foregroundColor: onPrimary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radiusMedium),
          ),
          textStyle: _textTheme(colorScheme).labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
          foregroundColor: primary,
          side: BorderSide(color: primary, width: 1.5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radiusMedium),
          ),
          textStyle: _textTheme(colorScheme).labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
          foregroundColor: primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainer,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
          borderSide: BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
          borderSide: BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
          borderSide: BorderSide(color: error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
          borderSide: BorderSide(color: error, width: 2),
        ),
        labelStyle: _textTheme(colorScheme).bodyMedium?.copyWith(
              color: onSurfaceVariant,
            ),
        hintStyle: _textTheme(colorScheme).bodyMedium?.copyWith(
              color: onSurfaceVariant.withValues(alpha: 0.4),
            ),
        floatingLabelStyle: _textTheme(colorScheme).bodyMedium?.copyWith(
              color: primary,
              fontWeight: FontWeight.w500,
            ),
        errorStyle: _textTheme(colorScheme).bodySmall?.copyWith(
              color: error,
            ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusSmall),
        ),
        side: BorderSide(color: outlineVariant),
        labelStyle: _textTheme(colorScheme).labelMedium,
        backgroundColor: surfaceContainer,
        deleteIconColor: onSurfaceVariant,
        selectedColor: primaryContainer,
        secondarySelectedColor: secondaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        elevation: _elevationLevel0,
        pressElevation: _elevationLevel1,
      ),
      dividerTheme: DividerThemeData(
        color: outlineVariant,
        thickness: 0.5,
        space: 1,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        elevation: _elevationLevel3,
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: _textTheme(colorScheme).labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
        unselectedLabelStyle: _textTheme(colorScheme).labelSmall,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
      dialogTheme: DialogThemeData(
        elevation: _elevationLevel4,
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusXLarge),
        ),
        titleTextStyle: _textTheme(colorScheme).titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
        contentTextStyle: _textTheme(colorScheme).bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: onSurface.withValues(alpha: 0.92),
        contentTextStyle: _textTheme(colorScheme).bodyMedium?.copyWith(
              color: surface,
            ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
        ),
        elevation: _elevationLevel3,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: primaryContainer,
        circularTrackColor: primaryContainer,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: primaryContainer,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.12),
        valueIndicatorColor: primary,
        valueIndicatorTextStyle:
            _textTheme(colorScheme).labelSmall?.copyWith(color: onPrimary),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radiusMedium),
        ),
        tileColor: Colors.transparent,
        selectedTileColor: primaryContainer,
        iconColor: onSurfaceVariant,
        textColor: onSurface,
        titleTextStyle: _textTheme(colorScheme).titleMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
        subtitleTextStyle: _textTheme(colorScheme).bodyMedium?.copyWith(
              color: onSurfaceVariant,
            ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: _elevationLevel3,
        backgroundColor: surface,
        indicatorColor: primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return _textTheme(colorScheme).labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: primary,
                );
          }
          return _textTheme(colorScheme).labelSmall?.copyWith(
                color: onSurfaceVariant,
              );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primary, size: 24);
          }
          return IconThemeData(color: onSurfaceVariant, size: 24);
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: onSurfaceVariant,
        indicatorColor: primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: _textTheme(colorScheme).labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
        unselectedLabelStyle: _textTheme(colorScheme).labelLarge,
        dividerColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: onSurface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(_radiusSmall),
        ),
        textStyle: _textTheme(colorScheme).labelMedium?.copyWith(
              color: surface,
            ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused) ||
              states.contains(WidgetState.dragged)) {
            return onSurfaceVariant.withValues(alpha: 0.4);
          }
          return onSurfaceVariant.withValues(alpha: 0.2);
        }),
        trackColor: WidgetStateProperty.all(Colors.transparent),
        thickness: WidgetStateProperty.all(6),
        radius: const Radius.circular(3),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      }),
    );
  }

  static TextTheme _textTheme(ColorScheme colorScheme) {
    return TextTheme(
      displayLarge: TextStyle(fontFamily: 'Georgia', fontSize: 57, fontWeight: FontWeight.w400, letterSpacing: -1.5, height: 1.12, color: colorScheme.onSurface),
      displayMedium: TextStyle(fontFamily: 'Georgia', fontSize: 45, fontWeight: FontWeight.w400, letterSpacing: -1, height: 1.16, color: colorScheme.onSurface),
      displaySmall: TextStyle(fontFamily: 'Georgia', fontSize: 36, fontWeight: FontWeight.w400, letterSpacing: -0.5, height: 1.22, color: colorScheme.onSurface),
      headlineLarge: TextStyle(fontFamily: 'Georgia', fontSize: 32, fontWeight: FontWeight.w500, letterSpacing: -0.5, height: 1.25, color: colorScheme.onSurface),
      headlineMedium: TextStyle(fontFamily: 'Georgia', fontSize: 28, fontWeight: FontWeight.w500, letterSpacing: -0.25, height: 1.29, color: colorScheme.onSurface),
      headlineSmall: TextStyle(fontFamily: 'Georgia', fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: 0, height: 1.33, color: colorScheme.onSurface),
      titleLarge: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: 0, height: 1.27, color: colorScheme.onSurface),
      titleMedium: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.15, height: 1.5, color: colorScheme.onSurface),
      titleSmall: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1, height: 1.43, color: colorScheme.onSurface),
      bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: 0.5, height: 1.5, color: colorScheme.onSurface),
      bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: 0.25, height: 1.43, color: colorScheme.onSurface),
      bodySmall: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: 0.4, height: 1.33, color: colorScheme.onSurfaceVariant),
      labelLarge: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1, height: 1.43, color: colorScheme.onSurface),
      labelMedium: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5, height: 1.33, color: colorScheme.onSurfaceVariant),
      labelSmall: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5, height: 1.45, color: colorScheme.onSurfaceVariant),
    );
  }
}

class AppMotion {
  static const Duration instant = Duration.zero;
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration standard = Duration(milliseconds: 250);
  static const Duration moderate = Duration(milliseconds: 350);
  static const Duration slow = Duration(milliseconds: 500);

  static const Curve standardEase = Curves.easeInOutCubic;
  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeIn = Curves.easeInCubic;
  static const Curve entrance = Curves.easeOutCubic;

  static Duration effectiveDuration(BuildContext context, Duration base) {
    if (MediaQuery.of(context).disableAnimations) return Duration.zero;
    return base;
  }

  static Curve effectiveCurve(BuildContext context, Curve base) {
    if (MediaQuery.of(context).disableAnimations) return Curves.linear;
    return base;
  }
}

class ReducedMotionBuilder extends StatelessWidget {
  const ReducedMotionBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool reduceMotion) builder;

  @override
  Widget build(BuildContext context) =>
      builder(context, MediaQuery.of(context).disableAnimations);
}
