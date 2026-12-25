import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/feature/points/widgets/points_chip.dart';
import 'package:masjid/shared/ui/student_status_badge.dart';

enum _PointsAction { reward, deduct }

/// One student of a circle. An action that is null is not offered.
class StudentListItemWidget extends StatelessWidget {
  const StudentListItemWidget({
    super.key,
    required this.student,
    this.onOpen,
    this.onRecite,
    this.onReward,
    this.onDeduct,
    this.selected,
  });

  final LocalStudent student;
  final VoidCallback? onOpen;
  final VoidCallback? onRecite;
  final VoidCallback? onReward;
  final VoidCallback? onDeduct;

  /// Null outside of choosing several students.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final points = student.pointsTotal;
    final selected = this.selected;
    return Material(
      color: AppColor.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              if (selected != null)
                Checkbox(
                  value: selected,
                  onChanged: onOpen == null ? null : (_) => onOpen!(),
                )
              else
                _StudentAvatar(
                  letter: student.fullName.characters.firstOrNull ?? '؟',
                  status: student.status,
                ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      style: AppTextStyle.headlineMd(
                        context,
                      ).copyWith(color: AppColor.primary, fontSize: 16),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (points != null) PointsChip(points: points),
                        Text(
                          student.publicCode,
                          style: AppTextStyle.bodyMd(
                            context,
                          ).copyWith(color: AppColor.outline, fontSize: 13),
                        ),
                        // Nearly everyone is active. Only the others stand out.
                        if (student.status != 'active')
                          StudentStatusBadge(status: student.status),
                      ],
                    ),
                  ],
                ),
              ),
              if (selected == null) ..._actions(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _actions() => [
    if (onRecite != null)
      IconButton(
        onPressed: onRecite,
        tooltip: 'تسجيل تسميع',
        icon: const Icon(
          Icons.chrome_reader_mode_outlined,
          color: AppColor.inverseSurface,
          size: AppIconSize.md,
        ),
      ),
    if (onReward != null || onDeduct != null)
      PopupMenuButton<_PointsAction>(
        tooltip: 'النقاط',
        icon: const Icon(
          Icons.more_vert_rounded,
          color: AppColor.onSurfaceVariant,
        ),
        itemBuilder: (_) => [
          if (onReward != null)
            const PopupMenuItem(
              value: _PointsAction.reward,
              child: _MenuLine(
                icon: Icons.card_giftcard_rounded,
                text: 'منح مكافأة',
                color: AppColor.primaryContainer,
              ),
            ),
          if (onReward != null && onDeduct != null) const PopupMenuDivider(),
          if (onDeduct != null)
            const PopupMenuItem(
              value: _PointsAction.deduct,
              child: _MenuLine(
                icon: Icons.remove_circle_outline_rounded,
                text: 'خصم نقاط',
                color: AppColor.error,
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

class _StudentAvatar extends StatelessWidget {
  final String letter;
  final String status;
  const _StudentAvatar({required this.letter, required this.status});

  @override
  Widget build(BuildContext context) {
    final (background, color) = switch (status) {
      'active' => (AppColor.primaryFixed, AppColor.primary),
      'archived' => (AppColor.errorContainer, AppColor.error),
      _ => (AppColor.surfaceVariant, AppColor.outline),
    };
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: AppTextStyle.headlineMd(
          context,
        ).copyWith(color: color, fontSize: 20),
      ),
    );
  }
}
