import 'package:masjid_core/constant/export_theme_files.dart';

/// An icon, what is going on, and what to do about it. The shape every empty
/// and failed screen shares.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.iconColor,
    this.iconBackground,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String? message;
  final Color? iconColor;
  final Color? iconBackground;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xl,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: iconBackground ?? context.colors.muted,
          child: Icon(
            icon,
            size: AppIconSize.lg,
            color: iconColor ?? context.colors.mutedForeground,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyle.bodyLg(
            context,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
        if (message case final message?) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyle.bodyMd(
              context,
            ).copyWith(color: context.colors.mutedForeground),
          ),
        ],
        for (final action in actions) ...[
          const SizedBox(height: AppSpacing.md),
          action,
        ],
      ],
    ),
  );
}
