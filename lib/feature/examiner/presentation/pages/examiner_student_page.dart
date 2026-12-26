import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/examiner/presentation/widgets/exams/student_header_card.dart';
import 'package:masjid/feature/examiner/presentation/widgets/students/student_actions.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/exams_list_view.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';

/// A student for the examiner: their exams, and what can be recorded.
class ExaminerStudentPage extends StatelessWidget {
  const ExaminerStudentPage({super.key, required this.student});

  final ExaminerStudentModel student;

  Future<void> _record(BuildContext context, ExamType type) async {
    final exams = context.read<ExamsCubit>();
    final saved = await context.push<bool>(
      Routes.examForm,
      extra: ExamFormArgs(
        type: type,
        studentId: student.id,
        studentName: student.fullName,
        circleId: student.circle?.id,
        circleName: student.circle?.name,
      ),
    );
    if (saved == true && !exams.isClosed) await exams.refresh();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ExamsCubit(repository: getIt(), scope: MosqueStudentExams(student.id))
          ..load(),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: PageAppBar(title: student.fullName),
        floatingActionButton: AccessBuilder(
          builder: (context, access) => StudentActions(
            student: student,
            access: access,
            onExam: (type) => _record(context, type),
          ),
        ),
        body: ExamsListView(
          header: StudentHeaderCard(student: student),
          // The last exam can be scrolled clear of the buttons.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            96,
          ),
        ),
      ),
    ),
  );
}
