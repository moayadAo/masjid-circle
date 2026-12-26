import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_app_bar.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/students_tab.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// A circle the teacher helps in: its students, to record recitations for.
/// No attendance, points or profiles, which belong to its own teachers.
class HelperCirclePage extends StatelessWidget {
  const HelperCirclePage({
    super.key,
    required this.circleId,
    required this.circleName,
  });

  final int circleId;
  final String circleName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          CircleStudentsCubit(repository: getIt(), circleId: circleId)..load(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: CircleDetailsAppBar(circleName: circleName),
          body: StudentsTab(circleId: circleId, recitationsOnly: true),
        ),
      ),
    );
  }
}
