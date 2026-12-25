import 'package:masjid/core/constant/export_theme_files.dart';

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
          color: AppColor.tertiaryFixed.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.star_rounded,
              size: AppIconSize.xs,
              color: AppColor.tertiary,
            ),
            const SizedBox(width: 2),
            Text(
              '$points',
              textDirection: TextDirection.ltr,
              style: AppTextStyle.labelLg(
                context,
                AppColor.onTertiaryContainer,
                13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
