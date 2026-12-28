import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_group.dart';

/// Lines that belong together, on one card.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppGroup(children: children);
}

/// One line that opens something.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.isDanger = false,
    this.leaves = false,
  });

  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback? onTap;

  /// Takes something away.
  final bool isDanger;

  /// Opens the browser.
  final bool leaves;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isDanger ? colors.dangerStrong : colors.foreground;
    final hint = this.hint;
    return ListTile(
      onTap: onTap,
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(icon, color: isDanger ? color : colors.mutedForeground),
      title: Text(
        label,
        style: AppTextStyle.bodyMd(context).copyWith(color: color),
      ),
      subtitle: hint == null
          ? null
          : Text(hint, style: AppTextStyle.caption(context)),
      trailing: Icon(
        leaves ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
        color: colors.mutedForeground,
        size: AppIconSize.sm,
      ),
    );
  }
}
