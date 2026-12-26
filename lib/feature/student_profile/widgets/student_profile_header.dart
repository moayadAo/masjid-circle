import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/student_profile/data_source/model/student_detail_model.dart';
import 'package:masjid/shared/ui/student_status_badge.dart';

class StudentProfileHeader extends StatelessWidget {
  final StudentDetailModel student;

  const StudentProfileHeader({super.key, required this.student});

  Color _avatarBg(BuildContext context) => switch (student.status) {
    'active' => context.colors.primarySurface,
    'inactive' => context.colors.muted,
    _ => context.colors.dangerSurface,
  };

  Color _avatarFg(BuildContext context) => switch (student.status) {
    'active' => context.colors.primary,
    'inactive' => context.colors.mutedForeground,
    _ => context.colors.danger,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Avatar ───────────────────────────────────────
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _avatarBg(context),
              shape: BoxShape.circle,
              border: Border.all(
                color: context.colors.primary.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              student.avatarLetter,
              style: AppTextStyle.headlineMd(
                context,
              ).copyWith(color: _avatarFg(context), fontSize: 28),
            ),
          ),
          const SizedBox(width: AppSpacing.md),

          // ── Name + code + status ─────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.fullName,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(color: context.colors.foreground, fontSize: 18),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Icon(
                      Icons.badge_outlined,
                      size: AppIconSize.xs,
                      color: context.colors.mutedForeground,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      student.publicCode,
                      style: AppTextStyle.bodyMd(context).copyWith(
                        color: context.colors.mutedForeground,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                StudentStatusBadge(status: student.status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
