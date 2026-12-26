import 'package:flutter/material.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';
import 'package:masjid_core/design_app/typography/font_app.dart';

class AppTextStyle {
  static TextStyle _baseStyle(
    BuildContext context, {
    double? size,
    FontWeight? weight,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: FontApp.family,
      fontSize: size,
      fontWeight: weight,
      color: color ?? context.colors.foreground,
    );
  }

  static TextStyle headlineLg(BuildContext context) =>
      _baseStyle(context, size: 32, weight: FontWeight.w600);
  static TextStyle headlineMd(BuildContext context) =>
      _baseStyle(context, size: 24, weight: FontWeight.w500);
  static TextStyle bodyLg(BuildContext context) =>
      _baseStyle(context, size: 18, weight: FontWeight.w400);
  static TextStyle bodyMd(BuildContext context) =>
      _baseStyle(context, size: 16, weight: FontWeight.w400);
  static TextStyle labelLg(
    BuildContext context,
    Color? color,
    double? fontSize,
  ) => _baseStyle(
    context,
    size: fontSize ?? 14,
    weight: FontWeight.w600,
    color: color,
  );
}
