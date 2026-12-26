import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/bottom_sheet_frame.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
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
  final ValueChanged<ExamType> onExam;

  Future<void> _exam(BuildContext context, List<ExamType> types) async {
    final type = types.length == 1
        ? types.single
        : await showFormSheet<ExamType>(
            context,
            (_) => _ExamTypePicker(types: types),
          );
    if (type != null) onExam(type);
  }

  @override
  Widget build(BuildContext context) {
    if (!student.isActive) return const SizedBox.shrink();
    // A recitation is always filed on the student's own circle.
    final circle = student.circle;
    final cycleId = access.cycleId;
    final exams = [
      if (access.can('can_create_juz_exam')) ExamType.juz,
      if (access.can('can_create_awqaf_exam')) ExamType.awqaf,
    ];
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        if (access.can('can_create_recitation') &&
            circle != null &&
            cycleId != null)
          FloatingActionButton.extended(
            heroTag: 'recite',
            backgroundColor: context.colors.primarySurface,
            foregroundColor: context.colors.primaryStrong,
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
        if (exams.isNotEmpty)
          FloatingActionButton.extended(
            heroTag: 'exam',
            onPressed: () => _exam(context, exams),
            icon: const Icon(Icons.add_rounded),
            label: const Text('اختبار'),
          ),
      ],
    );
  }
}

class _ExamTypePicker extends StatelessWidget {
  const _ExamTypePicker({required this.types});

  final List<ExamType> types;

  @override
  Widget build(BuildContext context) => BottomSheetFrame(
    title: 'ما نوع الاختبار؟',
    child: Column(
      children: [
        for (final type in types)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(type.label),
            subtitle: Text(switch (type) {
              ExamType.juz => 'جزء واحد يقيّمه مختبِر المسجد',
              ExamType.awqaf => 'مجموعة أجزاء بدرجة من وزارة الأوقاف',
            }),
            onTap: () => Navigator.pop(context, type),
          ),
      ],
    ),
  );
}
