import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_group.dart';

/// A student of the mosque. Pressing anywhere opens the profile.
class StudentCard extends StatelessWidget {
  const StudentCard({super.key, required this.student, required this.onTap});

  final ExaminerStudentModel student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppRow(
    title: student.fullName,
    lines: [
      [?student.circle?.name, ltr(student.publicCode)].join('، '),
    ],
    // Nearly everyone is active, so only the others are marked.
    trailing: student.isActive
        ? null
        : StudentStatusBadge(status: student.status),
    onTap: onTap,
  );
}
