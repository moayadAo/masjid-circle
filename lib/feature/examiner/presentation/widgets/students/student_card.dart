import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_card.dart';

/// A student of the mosque. Pressing anywhere opens the profile.
class StudentCard extends StatelessWidget {
  const StudentCard({super.key, required this.student, required this.onTap});

  final ExaminerStudentModel student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = student.isActive;
    final details = [?student.circle?.name, ltr(student.publicCode)];
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          _Avatar(student: student),
          12.sbW,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.fullName,
                  style: AppTextStyle.labelLg(
                    context,
                    active
                        ? context.colors.primary
                        : context.colors.mutedForeground,
                    16,
                  ),
                ),
                for (final detail in details)
                  Text(
                    detail,
                    style: AppTextStyle.labelLg(
                      context,
                      context.colors.mutedForeground,
                      13,
                    ),
                  ),
              ],
            ),
          ),
          // Nearly everyone is active, so only the others are marked.
          if (!active) StudentStatusBadge(status: student.status),
          Icon(
            Icons.chevron_right_rounded,
            color: context.colors.mutedForeground,
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.student});

  final ExaminerStudentModel student;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: 24,
      backgroundColor: context.colors.primarySurface,
      child: Text(
        student.initials,
        style: AppTextStyle.labelLg(context, context.colors.primary, 16),
      ),
    ),
  );
}
