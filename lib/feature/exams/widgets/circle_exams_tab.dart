import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/exams_list_view.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// The exams of a circle's students, for its teacher to read.
class CircleExamsTab extends StatelessWidget {
  const CircleExamsTab({super.key, required this.circleId});

  final int circleId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ExamsCubit(repository: getIt(), scope: CircleExams(circleId))..load(),
    child: ExamsListView(
      students: [
        for (final student
            in context.watch<CircleStudentsCubit>().state.items ?? const [])
          (id: student.id, name: student.fullName),
      ],
    ),
  );
}
