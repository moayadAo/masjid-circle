import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/routing/app_router.dart';

/// What the examiner may record for a student. Nothing for an inactive one.
class StudentActions extends StatelessWidget {
  const StudentActions({
    super.key,
    required this.student,
    required this.access,
    required this.onExam,
  });

  final ExaminerStudentModel student;
  final AccessContext access;
  final VoidCallback onExam;

  @override
  Widget build(BuildContext context) {
    if (!student.isActive) return const SizedBox.shrink();
    // A recitation is always filed on the student's own circle.
    final circle = student.circle;
    final cycleId = access.cycleId;
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        if (access.can('can_create_recitation') &&
            circle != null &&
            cycleId != null)
          FloatingActionButton.extended(
            heroTag: 'recite',
            backgroundColor: AppColor.secondaryContainer,
            foregroundColor: AppColor.onSecondaryContainer,
            onPressed: () => context.push(
              Routes.recitationForm,
              extra: RecitationFormArgs(
                studentId: student.id,
                studentName: student.fullName,
                circleId: circle.id,
                cycleId: cycleId,
              ),
            ),
            icon: const Icon(Icons.menu_book_rounded),
            label: const Text('تسميع'),
          ),
        if (access.can('can_create_juz_exam'))
          FloatingActionButton.extended(
            heroTag: 'exam',
            onPressed: onExam,
            icon: const Icon(Icons.add_rounded),
            label: const Text('اختبار'),
          ),
      ],
    );
  }
}
