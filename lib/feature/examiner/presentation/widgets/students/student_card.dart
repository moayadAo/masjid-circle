import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/shared/ui/student_status_badge.dart';

import '../../../data/models/examiner_student_model.dart';

class StudentCard extends StatelessWidget {
  final ExaminerStudentModel student;
  final VoidCallback onTap;

  const StudentCard({super.key, required this.student, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = student.isActive;

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColor.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Opacity(
        opacity: active ? 1 : 0.7,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Avatar(student: student),
            12.sbW,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          student.fullName,
                          style: AppTextStyle.headlineMd(context).copyWith(
                            color: active
                                ? AppColor.primary
                                : AppColor.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      StudentStatusBadge(status: student.status),
                    ],
                  ),
                  6.sbH,
                  if (student.circle != null)
                    _InfoLine(
                      icon: Icons.menu_book_rounded,
                      text: student.circle!.name,
                    ),
                  4.sbH,
                  _InfoLine(
                    icon: Icons.fingerprint_rounded,
                    text: student.publicCode,
                  ),
                  10.sbH,
                  SizedBox(
                    height: 40.h,
                    child: ElevatedButton.icon(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: active
                            ? AppColor.primary
                            : AppColor.surfaceVariant,
                        foregroundColor: active
                            ? AppColor.onPrimary
                            : AppColor.onSurfaceVariant,
                      ),
                      icon: Icon(
                        active ? Icons.quiz_rounded : Icons.visibility_outlined,
                        size: 18.sp,
                      ),
                      label: Text(active ? 'فتح ملف الطالب' : 'عرض فقط'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final ExaminerStudentModel student;
  const _Avatar({required this.student});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64.w,
      height: 64.w,
      decoration: const BoxDecoration(
        color: AppColor.secondaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        student.initials,
        style: AppTextStyle.labelLg(context, AppColor.primary, 18),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16.sp, color: AppColor.onSurfaceVariant),
        4.sbW,
        Expanded(
          child: Text(
            text,
            style: AppTextStyle.labelLg(context, AppColor.onSurfaceVariant, 13),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
