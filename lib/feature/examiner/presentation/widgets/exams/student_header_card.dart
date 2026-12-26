import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/student_status_badge.dart';

class StudentHeaderCard extends StatelessWidget {
  final ExaminerStudentModel student;

  const StudentHeaderCard({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: 0.05),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: context.colors.primarySurface,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              student.initials,
              style: AppTextStyle.labelLg(context, context.colors.primary, 20),
            ),
          ),
          12.sbW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.fullName, style: AppTextStyle.headlineMd(context)),
                if (!student.isActive) ...[
                  6.sbH,
                  StudentStatusBadge(status: student.status),
                ],
                6.sbH,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (student.circle != null)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.primarySurface,
                          borderRadius: BorderRadius.circular(999.r),
                        ),
                        child: Text(
                          student.circle!.name,
                          style: AppTextStyle.labelLg(
                            context,
                            context.colors.primaryStrong,
                            12,
                          ),
                        ),
                      ),
                    Text(
                      '#${student.publicCode}',
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.mutedForeground,
                        12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
