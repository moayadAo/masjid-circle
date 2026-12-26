import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

enum _Kind { primary, secondary, destructive }

/// The buttons of the app. A screen has one primary button: what most people
/// came to do.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : _kind = _Kind.primary;

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : _kind = _Kind.secondary;

  /// Takes something away from someone.
  const AppButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : _kind = _Kind.destructive;

  final String label;
  final IconData? icon;

  /// Null while it cannot be pressed.
  final VoidCallback? onPressed;

  /// Working on it. Cannot be pressed a second time.
  final bool loading;

  /// As wide as the place it is in.
  final bool expand;
  final _Kind _kind;

  static const double minHeight = 52;

  @override
  Widget build(BuildContext context) {
    final onPressed = loading ? null : this.onPressed;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          const LoadingIndicator(width: 20, height: 20),
          const SizedBox(width: AppSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: AppIconSize.sm),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final size = Size(expand ? double.infinity : 0, minHeight);
    return switch (_kind) {
      _Kind.primary => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: size),
        child: child,
      ),
      _Kind.destructive => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: size,
          backgroundColor: context.colors.danger,
          foregroundColor: context.colors.onDanger,
        ),
        child: child,
      ),
      _Kind.secondary => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(minimumSize: size),
        child: child,
      ),
    };
  }
}
