import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/widgets/page_app_bar.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/exams_list_view.dart';

/// One student's exams this cycle, for their teacher.
class StudentExamsPage extends StatelessWidget {
  const StudentExamsPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  final int studentId;
  final String studentName;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ExamsCubit(repository: getIt(), scope: OwnStudentExams(studentId))
          ..load(),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: PageAppBar(
          title: studentName.isEmpty ? 'الاختبارات' : 'اختبارات $studentName',
        ),
        body: const ExamsListView(),
      ),
    ),
  );
}
