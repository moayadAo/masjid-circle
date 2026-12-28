import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/feature/points/widgets/points_chip.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/student_status_badge.dart';

enum _PointsAction { reward, deduct }

/// One student of a circle. An action that is null is not offered.
class StudentListItemWidget extends StatelessWidget {
  const StudentListItemWidget({
    super.key,
    required this.student,
    this.onTap,
    this.onProfile,
    this.onReward,
    this.onDeduct,
    this.selected,
  });

  final LocalStudent student;

  /// What a teacher does with a student in a lesson.
  final VoidCallback? onTap;
  final VoidCallback? onProfile;
  final VoidCallback? onReward;
  final VoidCallback? onDeduct;

  /// Null outside of choosing several students.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final points = student.pointsTotal;
    final selected = this.selected;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            if (selected != null)
              Checkbox(
                value: selected,
                onChanged: onTap == null ? null : (_) => onTap!(),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.fullName, style: AppTextStyle.row(context)),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (points != null) PointsChip(points: points),
                      Text(
                        student.publicCode,
                        style: AppTextStyle.caption(context),
                      ),
                      // Nearly everyone is active. Only the others stand out.
                      if (student.status != 'active')
                        StudentStatusBadge(status: student.status),
                    ],
                  ),
                ],
              ),
            ),
            if (selected == null) ..._actions(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context) => [
    if (onProfile != null)
      IconButton(
        onPressed: onProfile,
        tooltip: 'ملف الطالب',
        icon: Icon(Icons.badge_outlined, color: context.colors.mutedForeground),
      ),
    if (onReward != null || onDeduct != null)
      PopupMenuButton<_PointsAction>(
        tooltip: 'النقاط',
        icon: Icon(
          Icons.more_vert_rounded,
          color: context.colors.mutedForeground,
        ),
        itemBuilder: (_) => [
          if (onReward != null)
            PopupMenuItem(
              value: _PointsAction.reward,
              child: _MenuLine(
                icon: Icons.card_giftcard_rounded,
                text: 'منح مكافأة',
                color: context.colors.primary,
              ),
            ),
          if (onReward != null && onDeduct != null) const PopupMenuDivider(),
          if (onDeduct != null)
            PopupMenuItem(
              value: _PointsAction.deduct,
              child: _MenuLine(
                icon: Icons.remove_circle_outline_rounded,
                text: 'خصم نقاط',
                color: context.colors.danger,
              ),
            ),
        ],
        onSelected: (action) => switch (action) {
          _PointsAction.reward => onReward!(),
          _PointsAction.deduct => onDeduct!(),
        },
      ),
  ];
}

class _MenuLine extends StatelessWidget {
  const _MenuLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: color, size: AppIconSize.sm),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Text(
          text,
          style: AppTextStyle.bodyMd(context).copyWith(color: color),
        ),
      ),
    ],
  );
}
