import 'package:masjid_core/constant/export_theme_files.dart';

/// A student's balance, small.
class PointsChip extends StatelessWidget {
  const PointsChip({super.key, required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'النقاط $points',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: context.colors.accentSurface.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star_rounded,
              size: AppIconSize.xs,
              color: context.colors.accentStrong,
            ),
            const SizedBox(width: 2),
            Text(
              '$points',
              textDirection: TextDirection.ltr,
              style: AppTextStyle.labelLg(
                context,
                context.colors.accentStrong,
                13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
