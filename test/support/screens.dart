import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/widgets/app_scope.dart';
import 'package:masjid/feature/attendance/presentation/pages/attendance_session_page.dart';
import 'package:masjid/feature/bug_report/presentation/pages/bug_report_page.dart';
import 'package:masjid/feature/circle_reports/presentation/pages/student_report_page.dart';
import 'package:masjid/feature/circle_reports/widgets/circle_reports_tab.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details_page.dart';
import 'package:masjid/feature/circles/presentation/pages/my_circles_page.dart';
import 'package:masjid/feature/examiner/presentation/pages/examiner_home_page.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/presentation/pages/exam_form_page.dart';
import 'package:masjid/feature/notifications/presentation/pages/notifications_page.dart';
import 'package:masjid/feature/points/presentation/pages/points_ledger_page.dart';
import 'package:masjid/feature/recitation/presentation/pages/recitation_page.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/presentation/pages/recitation_form_page.dart';
import 'package:masjid/feature/student_profile/presentation/pages/student_profile_page.dart';
import 'package:masjid/feature/sync_center/presentation/pages/sync_center_page.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';
import 'package:masjid_core/period/report_period.dart';

import 'harness.dart';
import 'offline.dart';

/// Someone who sees everything there is.
final fullAccess = AccessContext(
  abilities: {
    for (final a in [
      ...teacherAccess.abilities.keys,
      'can_grant_rewards',
      'can_deduct_points',
      'can_create_juz_exam',
      'can_create_awqaf_exam',
      'can_report_bugs',
    ])
      a: true,
  },
  features: {...teacherAccess.features, 'mobile_examiner': true},
  permissions: const [
    'index circles',
    'index juz exams',
    'index circle reports',
  ],
  circlesCount: 1,
  cycleId: 2,
);

/// The screens everyone's work goes through.
final mainScreens = <String, Widget Function()>{
  'my circles': () => const MyCirclesPage(),
  'a circle': () => const CircleDetailsPage(circleId: 1, circleName: 'النور'),
  'attendance': () => const AttendanceSessionPage(localId: 'server-2'),
  'finding a student': () => const RecitationPage(),
  'recording a recitation': () => const RecitationFormPage(
    args: RecitationFormArgs(
      studentId: 1,
      studentName: 'أنس الخطيب',
      circleId: 1,
      cycleId: 2,
      points: 120,
    ),
  ),
  'recording an exam': () => const ExamFormPage(
    args: ExamFormArgs(
      type: ExamType.juz,
      studentId: 1,
      studentName: 'أنس الخطيب',
      circleId: 1,
    ),
  ),
  'a student': () => const StudentProfilePage(studentId: 1),
  'points of a student': () =>
      const PointsLedgerPage(studentId: 1, studentName: 'أنس الخطيب'),
  'the report of a circle': () =>
      const Scaffold(body: CircleReportsTab(circleId: 1)),
  'the report of a student': () => const StudentReportPage(
    circleId: 1,
    studentId: 1,
    args: StudentReportArgs(
      name: 'أنس الخطيب',
      period: ReportPeriod.custom('2026-12-01', '2026-12-24'),
    ),
  ),
  'the examiner\'s home': () => const ExaminerHomePage(),
  'notifications': () => const NotificationsPage(),
  'the sync centre': () => const SyncCenterPage(),
  'reporting a problem': () => const BugReportPage(),
};

/// What the server says when all is well. Attendance and recitations come from
/// the copy on the phone.
Future<ResponseBody> recordedAnswers(RequestOptions request) async {
  const recorded = {
    '/reward-budget': 'reward_budget',
    '/point-transactions': 'points_ledger',
    '/juz-exams': 'exams',
    '/notifications': 'notifications',
    '/circles/1/summary': 'circle_report',
    '/circles/1/students/1/summary': 'student_report',
    '/students/1': 'student_profile',
  };
  final path = request.path;
  for (final MapEntry(key: end, value: name) in recorded.entries) {
    if (path.endsWith(end)) return FakeServer.json(200, fixture(name));
  }
  if (path.endsWith('/teacher/students')) {
    return FakeServer.json(200, {
      'data': [
        for (final (i, name) in ['أنس الخطيب', 'عبد الرحمن المصري'].indexed)
          {
            'id': i + 1,
            'public_code': 'STU-ANAS000$i',
            'full_name': name,
            'status': 'active',
            'circle': {'id': 1, 'name': 'حلقة النور'},
          },
      ],
      'meta': <Object>[],
    });
  }
  if (path.endsWith('/bootstrap') || path.endsWith('/sync')) {
    return FakePhone.applyAll(request);
  }
  throw DioException.connectionError(requestOptions: request, reason: 'off');
}

/// One screen on a phone of [size], as the user finds it.
Future<FakePhone> showScreen(
  WidgetTester tester,
  Widget page, {
  required Size size,
  double textScale = 1,
  bool dark = false,
  AccessContext? access,
  Future<ResponseBody> Function(RequestOptions) answer = recordedAnswers,
  Future<ResponseBody> Function(RequestOptions)? firstCopy,
}) async {
  await getIt.reset();
  useFakeSession();
  await during(tester, () => signIn(access ?? fullAccess));
  final phone = FakePhone()
    ..install()
    ..answer = firstCopy ?? answer;
  await during(tester, phone.engine.refresh);
  phone.answer = answer;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ScreenUtilBootstrap.init(
      builder: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: AppScope(child: page),
      ),
    ),
  );
  await settle(tester);
  return phone;
}

Future<void> leaveScreen(WidgetTester tester, FakePhone phone) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
  await during(tester, phone.dispose);
  await tester.pump();
}
