import 'package:flutter/material.dart';

import 'tokens.g.dart';

/// The app's colours by what they are for, light and dark. In a widget:
/// `context.colors.primary`.
///
/// The values are the tokens shared with the dashboard. A new identity replaces
/// `tokens.g.dart` and nothing else.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors._({
    required this.background,
    required this.foreground,
    required this.card,
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.primarySurface,
    required this.primaryStrong,
    required this.accentSurface,
    required this.accentStrong,
    required this.success,
    required this.successSurface,
    required this.successStrong,
    required this.warning,
    required this.warningSurface,
    required this.warningStrong,
    required this.danger,
    required this.onDanger,
    required this.dangerSurface,
    required this.dangerStrong,
    required this.info,
    required this.infoSurface,
    required this.infoStrong,
  });

  static const light = AppColors._(
    background: AppTokensLight.background,
    foreground: AppTokensLight.foreground,
    card: AppTokensLight.card,
    muted: AppTokensLight.muted,
    mutedForeground: AppTokensLight.mutedForeground,
    border: AppTokensLight.border,
    primary: AppTokensLight.primary,
    onPrimary: AppTokensLight.primaryForeground,
    primarySurface: AppTokensLight.sidebarAccent,
    primaryStrong: AppTokensLight.sidebarAccentForeground,
    accentSurface: AppTokensLight.accentSurface,
    accentStrong: AppTokensLight.accentStrong,
    success: AppTokensLight.success,
    successSurface: AppTokensLight.successSurface,
    successStrong: AppTokensLight.successStrong,
    warning: AppTokensLight.warning,
    warningSurface: AppTokensLight.warningSurface,
    warningStrong: AppTokensLight.warningStrong,
    danger: AppTokensLight.danger,
    onDanger: AppTokensLight.destructiveForeground,
    dangerSurface: AppTokensLight.dangerSurface,
    dangerStrong: AppTokensLight.dangerStrong,
    info: AppTokensLight.info,
    infoSurface: AppTokensLight.infoSurface,
    infoStrong: AppTokensLight.infoStrong,
  );

  static const dark = AppColors._(
    background: AppTokensDark.background,
    foreground: AppTokensDark.foreground,
    card: AppTokensDark.card,
    muted: AppTokensDark.muted,
    mutedForeground: AppTokensDark.mutedForeground,
    border: AppTokensDark.border,
    primary: AppTokensDark.primary,
    // White on this green is too pale to read, so the dashboard's is not used.
    onPrimary: AppTokensDark.background,
    primarySurface: AppTokensDark.sidebarAccent,
    primaryStrong: AppTokensDark.sidebarAccentForeground,
    accentSurface: AppTokensDark.accentSurface,
    accentStrong: AppTokensDark.accentStrong,
    success: AppTokensDark.success,
    successSurface: AppTokensDark.successSurface,
    successStrong: AppTokensDark.successStrong,
    warning: AppTokensDark.warning,
    warningSurface: AppTokensDark.warningSurface,
    warningStrong: AppTokensDark.warningStrong,
    danger: AppTokensDark.danger,
    onDanger: AppTokensDark.dangerForeground,
    dangerSurface: AppTokensDark.dangerSurface,
    dangerStrong: AppTokensDark.dangerStrong,
    info: AppTokensDark.info,
    infoSurface: AppTokensDark.infoSurface,
    infoStrong: AppTokensDark.infoStrong,
  );

  /// The page, and text on it.
  final Color background;
  final Color foreground;

  /// What lies on the page: cards, bars, sheets.
  final Color card;

  /// Quiet areas and fields.
  final Color muted;

  /// Text and icons of less weight, on any of the above.
  final Color mutedForeground;
  final Color border;

  /// The main action, titles and what is selected.
  final Color primary;
  final Color onPrimary;

  /// A tint of the main colour, and text on it.
  final Color primarySurface;
  final Color primaryStrong;

  /// Gold, for what stands out: points, an excellent rating.
  final Color accentSurface;
  final Color accentStrong;

  // Each tone has a colour for icons and lines, a tint, and text on the tint.
  final Color success;
  final Color successSurface;
  final Color successStrong;
  final Color warning;
  final Color warningSurface;
  final Color warningStrong;
  final Color danger;
  final Color onDanger;
  final Color dangerSurface;
  final Color dangerStrong;
  final Color info;
  final Color infoSurface;
  final Color infoStrong;

  /// There are only the two sets, so there is nothing to change one by one.
  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : other ?? this;
}

extension AppColorsOf on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
