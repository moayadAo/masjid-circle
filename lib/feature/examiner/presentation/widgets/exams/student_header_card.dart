import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_group.dart';

class StudentHeaderCard extends StatelessWidget {
  final ExaminerStudentModel student;

  const StudentHeaderCard({super.key, required this.student});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: AppGroup(
      children: [
        AppRow(
          title: student.fullName,
          lines: [?student.circle?.name, ltr(student.publicCode)],
          trailing: student.isActive
              ? null
              : StudentStatusBadge(status: student.status),
        ),
      ],
    ),
  );
}
