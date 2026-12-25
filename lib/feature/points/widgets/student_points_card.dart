import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/points/data/model/points_scope.dart';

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
    final small = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: AppColor.onPrimaryContainer);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColor.primary,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(points.scope.label, style: small),
          Text(
            '${points.total}',
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: AppTextStyle.headlineLg(
              context,
            ).copyWith(color: AppColor.onPrimary, fontWeight: FontWeight.w700),
          ),
          if (points.scope.isYear && points.cycleTotal != points.total)
            Text('منها ${points.cycleTotal} في هذه الدورة', style: small),
          if (rank != null) Text('الترتيب في الحلقة: $rank', style: small),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              _Action(
                icon: Icons.receipt_long_rounded,
                label: 'سجل النقاط',
                onTap: onOpenLedger,
              ),
              if (onReward case final onTap?)
                _Action(
                  icon: Icons.card_giftcard_rounded,
                  label: 'منح مكافأة',
                  onTap: onTap,
                ),
              if (onDeduct case final onTap?)
                _Action(
                  icon: Icons.remove_circle_outline_rounded,
                  label: 'خصم نقاط',
                  onTap: onTap,
                  color: AppColor.errorContainer,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColor.primaryFixed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.5)),
    ),
    icon: Icon(icon, size: AppIconSize.sm),
    label: Text(label),
  );
}
