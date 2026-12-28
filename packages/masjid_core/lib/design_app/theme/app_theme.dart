import 'package:flutter/material.dart';
import 'package:masjid_core/design_app/spacing_system/radius.dart';
import 'package:masjid_core/design_app/typography/font_app.dart';
import 'app_colors.dart';

/// The look of the app. It depends on nothing of this app but the tokens, so
/// that the parents' app can use the same.
abstract final class AppTheme {
  static final light = _build(Brightness.light, AppColors.light);
  static final dark = _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    const buttonText = TextStyle(
      fontFamily: FontApp.family,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      extensions: [colors],
      scaffoldBackgroundColor: colors.background,
      fontFamily: FontApp.family,
      dividerColor: colors.border,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        primaryContainer: colors.primarySurface,
        onPrimaryContainer: colors.primaryStrong,
        secondary: colors.primary,
        onSecondary: colors.onPrimary,
        secondaryContainer: colors.primarySurface,
        onSecondaryContainer: colors.primaryStrong,
        error: colors.danger,
        onError: colors.onDanger,
        surface: colors.background,
        onSurface: colors.foreground,
        surfaceContainerLowest: colors.card,
        surfaceContainerLow: colors.card,
        surfaceContainer: colors.card,
        surfaceContainerHigh: colors.card,
        surfaceContainerHighest: colors.muted,
        onSurfaceVariant: colors.mutedForeground,
        outline: colors.mutedForeground,
        outlineVariant: colors.border,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: field(colors.border),
        enabledBorder: field(colors.border),
        focusedBorder: field(colors.primary, 1.2),
        errorBorder: field(colors.danger),
        focusedErrorBorder: field(colors.danger, 1.2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          foregroundColor: colors.primary,
          // A tint, not an outline: it reads as a button on white and on the
          // page alike.
          backgroundColor: colors.primarySurface,
          side: BorderSide.none,
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: colors.primary,
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          shape: buttonShape,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: colors.mutedForeground,
          selectedBackgroundColor: colors.primary,
          selectedForegroundColor: colors.onPrimary,
          backgroundColor: colors.card,
          side: BorderSide(color: colors.border),
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        backgroundColor: colors.card,
        selectedColor: colors.primary,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: FontApp.family,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.onPrimary
                : colors.foreground,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.card,
        indicatorColor: colors.primarySurface,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: FontApp.family,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.mutedForeground,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.primary,
        unselectedLabelColor: colors.mutedForeground,
        indicatorColor: colors.primary,
        dividerColor: colors.border,
        labelStyle: buttonText,
        unselectedLabelStyle: buttonText.copyWith(fontWeight: FontWeight.w500),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.primary.withValues(alpha: 0.3),
        selectionHandleColor: colors.primary,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        // One with the page. What scrolls below it goes under the same colour.
        backgroundColor: colors.background,
        surfaceTintColor: colors.background,
        foregroundColor: colors.foreground,
        titleTextStyle: TextStyle(
          fontFamily: FontApp.family,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: colors.foreground,
        ),
      ),
    );
  }
}
