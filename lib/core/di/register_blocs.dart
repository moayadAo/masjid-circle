import 'package:get_it/get_it.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/examiner/presentation/cubit/all_juz_exams_cubit.dart';
import 'package:masjid/feature/examiner/presentation/cubit/examiner_students_cubit.dart';
import 'package:masjid/feature/examiner/presentation/cubit/juz_exam_form_cubit.dart';
import 'package:masjid/feature/examiner/presentation/cubit/student_juz_exams_cubit.dart';

/// Cubits shared by several screens. A cubit of one screen is created there.
void registerBlocs(GetIt getIt) {
  getIt
    ..registerFactory<AuthCubit>(
      () => AuthCubit(authService: getIt(), engine: getIt()),
    )
    ..registerFactory<ExaminerStudentsCubit>(
      () => ExaminerStudentsCubit(examinerService: getIt()),
    )
    ..registerFactory<StudentJuzExamsCubit>(
      () => StudentJuzExamsCubit(examinerService: getIt()),
    )
    ..registerFactory<AllJuzExamsCubit>(
      () => AllJuzExamsCubit(examinerService: getIt()),
    )
    ..registerFactory<JuzExamFormCubit>(
      () => JuzExamFormCubit(repository: getIt()),
    );
}
