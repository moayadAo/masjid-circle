import 'dart:io';
import 'package:flutter/material.dart';
import 'package:masjid/core/design_app/spacing_system/radius.dart';
import 'package:masjid/core/design_app/typography/font_app.dart';
import 'app_colors.dart';

ThemeData buildAppTheme() {
  final bool isIOS = Platform.isIOS;
  const buttonText = TextStyle(
    fontFamily: FontApp.family,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
  );

  return ThemeData(
    useMaterial3: true,

    platform: isIOS ? TargetPlatform.iOS : TargetPlatform.android,

    scaffoldBackgroundColor: AppColor.background,
    fontFamily: FontApp.family,

    colorScheme: const ColorScheme.light(
      brightness: Brightness.light,
      primary: AppColor.primary,
      onPrimary: AppColor.onPrimary,
      primaryContainer: AppColor.primaryContainer,
      onPrimaryContainer: AppColor.onPrimaryContainer,
      secondary: AppColor.secondary,
      onSecondary: AppColor.onSecondary,
      secondaryContainer: AppColor.secondaryContainer,
      onSecondaryContainer: AppColor.onSecondaryContainer,
      error: AppColor.error,
      onError: AppColor.onError,
      surface: AppColor.surface,
      onSurface: AppColor.onSurface,
      onSurfaceVariant: AppColor.onSurfaceVariant,
      outline: AppColor.outline,
      outlineVariant: AppColor.outlineVariant,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,

      contentPadding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: isIOS ? 10 : 12,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(isIOS ? 14 : 12),
        borderSide: const BorderSide(color: AppColor.border),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(isIOS ? 14 : 12),
        borderSide: const BorderSide(color: AppColor.border, width: 1),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(isIOS ? 14 : 12),
        borderSide: const BorderSide(color: AppColor.primary, width: 1.2),
      ),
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
        foregroundColor: AppColor.primary,
        side: const BorderSide(color: AppColor.outlineVariant),
        textStyle: buttonText,
        shape: buttonShape,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColor.surfaceContainerLowest,
      indicatorColor: AppColor.primaryFixed,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: FontApp.family,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? AppColor.primary
              : AppColor.onSurfaceVariant,
        ),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColor.primary,
      unselectedLabelColor: AppColor.onSurfaceVariant,
      indicatorColor: AppColor.primary,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isIOS ? 14 : 12),
        ),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColor.primary,
      selectionColor: AppColor.primary.withValues(alpha: 0.3),
      selectionHandleColor: AppColor.primary,
    ),

    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: AppColor.surfaceContainerLowest,
      foregroundColor: AppColor.primary,
      titleTextStyle: TextStyle(
        fontFamily: FontApp.family,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColor.primary,
      ),
    ),
  );
}
