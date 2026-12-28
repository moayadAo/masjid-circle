import 'package:flutter/material.dart';

import 'tokens.g.dart';

/// The app's colours by what they are for, light and dark. In a widget:
/// `context.colors.primary`.
///
/// The values are the tokens shared with the dashboard, but for the surfaces: a
/// phone is read in the sun and at arm's length, so its page is a step darker
/// than the white lying on it, and at night a step lighter than black. That is
/// what separates things here, not outlines and shadows. A new identity
/// replaces `tokens.g.dart` and [_Surfaces].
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
    required this.accent,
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
    background: _Surfaces.page,
    foreground: AppTokensLight.foreground,
    card: AppTokensLight.card,
    muted: _Surfaces.quiet,
    mutedForeground: AppTokensLight.mutedForeground,
    border: AppTokensLight.border,
    primary: AppTokensLight.primary,
    onPrimary: AppTokensLight.primaryForeground,
    primarySurface: AppTokensLight.sidebarAccent,
    primaryStrong: AppTokensLight.sidebarAccentForeground,
    accent: AppTokensLight.accent,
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
    background: _Surfaces.pageDark,
    foreground: AppTokensDark.foreground,
    card: _Surfaces.cardDark,
    muted: _Surfaces.quietDark,
    mutedForeground: _Surfaces.quietTextDark,
    border: _Surfaces.lineDark,
    primary: _Surfaces.greenDark,
    onPrimary: AppTokensDark.background,
    primarySurface: _Surfaces.greenSurfaceDark,
    primaryStrong: AppTokensDark.sidebarAccentForeground,
    accent: AppTokensDark.accent,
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

  /// What can be pressed and what is selected. Never a title or a decoration:
  /// green means "press here".
  final Color primary;
  final Color onPrimary;

  /// A tint of the main colour, and text on it.
  final Color primarySurface;
  final Color primaryStrong;

  /// Gold, for the mushaf, points and an excellent rating. [accent] is only for
  /// lines and shapes: it is too pale to read.
  final Color accent;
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

/// See [AppColors].
abstract final class _Surfaces {
  static const page = Color(0xFFEDF3EF);
  static const quiet = Color(0xFFE4ECE7);

  static const pageDark = Color(0xFF0D1511);
  static const cardDark = Color(0xFF18221C);
  static const quietDark = Color(0xFF24302A);
  static const quietTextDark = Color(0xFFA9BAB0);
  static const lineDark = Color(0xFF33413A);

  /// Light enough to be read as text, with dark letters on it as a button.
  static const greenDark = Color(0xFF4FBB8A);
  static const greenSurfaceDark = Color(0xFF1B3A2B);
}

extension AppColorsOf on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
