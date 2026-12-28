import 'package:flutter/material.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';
import 'package:masjid_core/design_app/typography/font_app.dart';

/// Four sizes carry a screen: [figure], [title], [row] and [caption]. The others
/// are for forms and long text.
class AppTextStyle {
  static TextStyle _baseStyle(
    BuildContext context, {
    double? size,
    FontWeight? weight,
    Color? color,
    double height = 1.45,
  }) {
    return TextStyle(
      fontFamily: FontApp.family,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color ?? context.colors.foreground,
    );
  }

  /// A number people came to read.
  static TextStyle figure(BuildContext context) =>
      _baseStyle(context, size: 34, weight: FontWeight.w700, height: 1.2);

  /// What a card or a sheet is about.
  static TextStyle title(BuildContext context) =>
      _baseStyle(context, size: 18, weight: FontWeight.w600);

  /// The first line of a row.
  static TextStyle row(BuildContext context) =>
      _baseStyle(context, size: 16, weight: FontWeight.w600);

  /// What is said beside or below something more important.
  static TextStyle caption(BuildContext context) => _baseStyle(
    context,
    size: 14,
    weight: FontWeight.w400,
    color: context.colors.mutedForeground,
  );

  static TextStyle headlineLg(BuildContext context) =>
      _baseStyle(context, size: 32, weight: FontWeight.w600);
  static TextStyle headlineMd(BuildContext context) =>
      _baseStyle(context, size: 22, weight: FontWeight.w600);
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
