import 'package:masjid/feature/points/data/model/points_scope.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_group.dart';

/// The balance on a student's profile, and what can be done with it.
class StudentPointsCard extends StatelessWidget {
  const StudentPointsCard({
    super.key,
    required this.points,
    required this.onOpenLedger,
    this.onReward,
    this.onDeduct,
  });

  final StudentPoints points;
  final VoidCallback onOpenLedger;

  /// Null hides the button.
  final VoidCallback? onReward;
  final VoidCallback? onDeduct;

  @override
  Widget build(BuildContext context) {
    final rank = points.rankInCircle;
    return AppGroup(
      children: [
        InkWell(
          onTap: onOpenLedger,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        points.scope.label,
                        style: AppTextStyle.caption(context),
                      ),
                    ),
                    Text(
                      'سجل النقاط',
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.primary,
                        14,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.colors.primary,
                    ),
                  ],
                ),
                Text(
                  '${points.total}',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  style: AppTextStyle.figure(context),
                ),
                if (points.scope.isYear && points.cycleTotal != points.total)
                  Text(
                    'منها ${points.cycleTotal} في هذه الدورة',
                    style: AppTextStyle.caption(context),
                  ),
                if (rank != null)
                  Text(
                    'الترتيب في الحلقة: $rank',
                    style: AppTextStyle.caption(context),
                  ),
              ],
            ),
          ),
        ),
        if (onReward != null || onDeduct != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                if (onReward case final onTap?)
                  Expanded(
                    child: TextButton.icon(
                      onPressed: onTap,
                      icon: const Icon(Icons.card_giftcard_rounded),
                      label: const Text('منح مكافأة'),
                    ),
                  ),
                if (onDeduct case final onTap?)
                  Expanded(
                    child: TextButton.icon(
                      onPressed: onTap,
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.dangerStrong,
                      ),
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      label: const Text('خصم نقاط'),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
