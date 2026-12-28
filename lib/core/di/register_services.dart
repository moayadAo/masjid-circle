import 'package:get_it/get_it.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/bug_report/data/screenshot_picker.dart';
import 'package:masjid/feature/circle_reports/data/circle_reports_service.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/daily_report/data/remote/daily_report_service.dart';
import 'package:masjid/feature/examiner/data_source/remote/examiner_service.dart';
import 'package:masjid/feature/exams/data/exams_repository.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/feature/points/data/remote/deductions_service.dart';
import 'package:masjid/feature/points/data/remote/points_service.dart';
import 'package:masjid/feature/points/data/remote/rewards_service.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation/data/student_lookup_repository.dart';
import 'package:masjid/feature/recitation_form/data/remote/surah_local_service.dart';
import 'package:masjid/feature/student_profile/data_source/remote/student_profile_service.dart';
import 'package:masjid/feature/sync_center/data/sync_center_repository.dart';
import 'package:masjid_core/push/push_registration.dart';

void registerServices(GetIt getIt) {
  getIt
    ..registerLazySingleton<AuthService>(
      () => AuthServiceImpl(apiConsumer: getIt()),
    )
    ..registerLazySingleton<ExaminerService>(
      () => ExaminerServiceImpl(apiConsumer: getIt()),
    )
    ..registerLazySingleton<StudentProfileService>(
      () => StudentProfileServiceImpl(apiConsumer: getIt()),
    )
    ..registerLazySingleton<DailyReportService>(
      () => DailyReportServiceImpl(apiConsumer: getIt()),
    )
    ..registerLazySingleton(() => PointsService(api: getIt()))
    ..registerLazySingleton(() => RewardsService(api: getIt()))
    ..registerLazySingleton(() => DeductionsService(api: getIt()))
    ..registerLazySingleton<SurahLocalService>(SurahLocalServiceImpl.new)
    ..registerLazySingleton<StudentLookupRepository>(
      () => StudentLookupRepository(api: getIt(), engine: getIt()),
    )
    ..registerLazySingleton<CirclesRepository>(
      () => CirclesRepository(engine: getIt()),
    )
    ..registerLazySingleton<AttendanceRepository>(
      () => AttendanceRepository(api: getIt(), engine: getIt()),
    )
    ..registerLazySingleton<RecitationsRepository>(
      () => RecitationsRepository(api: getIt(), engine: getIt()),
    )
    ..registerLazySingleton(
      () => ExamsRepository(api: getIt(), engine: getIt()),
    )
    ..registerLazySingleton(() => CircleReportsService(api: getIt()))
    ..registerLazySingleton(() => NotificationsRepository(api: getIt()))
    ..registerLazySingleton(
      () => PushRegistration(
        source: getIt(),
        account: getIt<NotificationsRepository>(),
      ),
    )
    ..registerLazySingleton<ScreenshotPicker>(PhoneScreenshotPicker.new)
    ..registerLazySingleton(
      () =>
          BugReportsRepository(api: getIt(), store: getIt<SyncEngine>().store),
    )
    ..registerLazySingleton<SyncCenterRepository>(
      () => SyncCenterRepository(engine: getIt()),
    );
}
