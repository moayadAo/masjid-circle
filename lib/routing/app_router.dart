import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/attendance/presentation/pages/attendance_session_page.dart';
import 'package:masjid/feature/attendance/presentation/pages/take_attendance_page.dart';
import 'package:masjid/feature/auth/presentation/pages/login_page.dart';
import 'package:masjid/feature/auth/presentation/pages/no_access_page.dart';
import 'package:masjid/feature/bug_report/presentation/pages/bug_report_page.dart';
import 'package:masjid/feature/bug_report/presentation/pages/bug_reports_page.dart';
import 'package:masjid/feature/circle_reports/presentation/pages/student_report_page.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details_page.dart';
import 'package:masjid/feature/circles/presentation/pages/helper_circle_page.dart';
import 'package:masjid/feature/circles/presentation/pages/my_circles_page.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/examiner/presentation/pages/examiner_home_page.dart';
import 'package:masjid/feature/examiner/presentation/pages/examiner_student_page.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/presentation/pages/exam_form_page.dart';
import 'package:masjid/feature/exams/presentation/pages/student_exams_page.dart';
import 'package:masjid/feature/notifications/presentation/pages/notifications_page.dart';
import 'package:masjid/feature/points/presentation/pages/points_ledger_page.dart';
import 'package:masjid/feature/points/presentation/pages/reward_grants_page.dart';
import 'package:masjid/feature/recitation/presentation/pages/recitation_page.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/presentation/pages/recitation_form_page.dart';
import 'package:masjid/feature/splash/presentation/pages/splash_page.dart';
import 'package:masjid/feature/student_profile/presentation/pages/student_profile_page.dart';
import 'package:masjid/feature/sync_center/presentation/pages/sync_center_page.dart';
import 'package:masjid/routing/export_route_files.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/shared/ui/error_page.dart';

export 'package:go_router/go_router.dart';

export 'routes.dart';

class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();

  static final router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: Routes.splash,
    redirect: _guard,
    routes: [
      // ── Splash ──────────────────────────────────────────────────
      GoRoute(
        path: Routes.splash,
        name: Routes.splash,
        pageBuilder: (ctx, state) => _fade(state, const SplashPage()),
      ),

      // ── Auth ─────────────────────────────────────────────────
      GoRoute(
        path: Routes.login,
        name: Routes.login,
        pageBuilder: (ctx, state) => _fade(state, const LoginPage()),
      ),
      GoRoute(
        path: Routes.noAccess,
        name: Routes.noAccess,
        pageBuilder: (ctx, state) =>
            _fade(state, NoAccessPage(message: state.extra as String?)),
      ),

      GoRoute(
        path: Routes.studentProfile,
        name: Routes.studentProfile,
        pageBuilder: (ctx, state) {
          final studentId = int.parse(state.pathParameters['studentId']!);
          return _slide(state, StudentProfilePage(studentId: studentId));
        },
      ),

      GoRoute(
        path: Routes.studentExams,
        name: Routes.studentExams,
        pageBuilder: (ctx, state) => _slide(
          state,
          StudentExamsPage(
            studentId: int.parse(state.pathParameters['studentId']!),
            studentName: state.extra as String? ?? '',
          ),
        ),
      ),
      GoRoute(
        path: Routes.pointsLedger,
        name: Routes.pointsLedger,
        pageBuilder: (ctx, state) => _slide(
          state,
          PointsLedgerPage(
            studentId: int.parse(state.pathParameters['studentId']!),
            studentName: state.extra as String? ?? '',
          ),
        ),
      ),
      GoRoute(
        path: Routes.rewardGrants,
        name: Routes.rewardGrants,
        pageBuilder: (ctx, state) => _slide(
          state,
          RewardGrantsPage(
            circleId: int.parse(state.pathParameters['circleId']!),
          ),
        ),
      ),

      GoRoute(
        path: Routes.studentReport,
        name: Routes.studentReport,
        pageBuilder: (ctx, state) => _slide(
          state,
          StudentReportPage(
            circleId: int.parse(state.pathParameters['circleId']!),
            studentId: int.parse(state.pathParameters['studentId']!),
            args: state.extra as StudentReportArgs,
          ),
        ),
      ),

      GoRoute(
        path: Routes.examinerHome,
        name: Routes.examinerHome,
        pageBuilder: (ctx, state) => _fade(state, const ExaminerHomePage()),
      ),
      GoRoute(
        path: Routes.studentJuzExams,
        name: Routes.studentJuzExams,
        pageBuilder: (ctx, state) {
          final student = state.extra as ExaminerStudentModel;
          return _slide(state, ExaminerStudentPage(student: student));
        },
      ),
      GoRoute(
        path: Routes.examForm,
        name: Routes.examForm,
        pageBuilder: (ctx, state) {
          final args = state.extra as ExamFormArgs;
          return _fade(state, ExamFormPage(args: args));
        },
      ),

      GoRoute(
        path: Routes.syncCenter,
        name: Routes.syncCenter,
        pageBuilder: (ctx, state) => _slide(state, const SyncCenterPage()),
      ),

      GoRoute(
        path: Routes.notifications,
        name: Routes.notifications,
        pageBuilder: (ctx, state) => _slide(state, const NotificationsPage()),
      ),
      GoRoute(
        path: Routes.bugReports,
        name: Routes.bugReports,
        pageBuilder: (ctx, state) => _slide(state, const BugReportsPage()),
      ),
      GoRoute(
        path: Routes.newBugReport,
        name: Routes.newBugReport,
        pageBuilder: (ctx, state) =>
            _slide(state, BugReportPage(errorCode: state.extra as String?)),
      ),

      // ── Main Teacher ─────────────────────────────────────────
      GoRoute(
        path: Routes.myCircles,
        name: Routes.myCircles,
        pageBuilder: (ctx, state) => _fade(state, const MyCirclesPage()),
        routes: [
          GoRoute(
            path: ':circleId',
            name: Routes.circleDetails,
            pageBuilder: (ctx, state) {
              final circleId = int.parse(state.pathParameters['circleId']!);
              final circleName = state.extra is String
                  ? state.extra as String
                  : state.uri.queryParameters['name'] ?? '';
              return _slide(
                state,
                CircleDetailsPage(
                  circleId: circleId,
                  circleName: circleName,
                  initialTab: CircleTab.values
                      .asNameMap()[state.uri.queryParameters['tab']],
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: Routes.helperCircle,
        name: Routes.helperCircle,
        pageBuilder: (ctx, state) => _slide(
          state,
          HelperCirclePage(
            circleId: int.parse(state.pathParameters['circleId']!),
            circleName: state.extra as String? ?? '',
          ),
        ),
      ),
      GoRoute(
        path: Routes.attendanceSession,
        name: Routes.attendanceSession,
        pageBuilder: (ctx, state) {
          final localId = state.pathParameters['sessionId']!;
          return _slide(state, AttendanceSessionPage(localId: localId));
        },
      ),

      GoRoute(
        path: Routes.takeAttendance,
        name: Routes.takeAttendance,
        pageBuilder: (ctx, state) => _fade(
          state,
          TakeAttendancePage(
            circleId: int.parse(state.pathParameters['circleId']!),
            date: state.uri.queryParameters['date'],
          ),
        ),
      ),

      // ── Assistant ────────────────────────────────────────────
      GoRoute(
        path: Routes.generalRecitation,
        name: Routes.generalRecitation,
        pageBuilder: (context, state) =>
            fadeScaleTransitionPage(state, const RecitationPage()),
      ),
      GoRoute(
        path: Routes.generalRecitationMain,
        name: Routes.generalRecitationMain,
        pageBuilder: (context, state) =>
            fadeScaleTransitionPage(state, const RecitationPage()),
      ),
      GoRoute(
        path: Routes.recitationForm,
        name: Routes.recitationForm,
        pageBuilder: (context, state) {
          final args = state.extra as RecitationFormArgs;
          return _fade(state, RecitationFormPage(args: args));
        },
      ),
    ],
    errorBuilder: (ctx, state) =>
        const ErrorPage(message: 'حدث خطأ أثناء التنقل'),
    debugLogDiagnostics: kDebugMode,
  );

  /// Opens what a notification leads to. The home screen is gone back to, not
  /// put on top of itself.
  static void openNotified(String location, {Object? extra}) {
    if (location == Routes.myCircles) return router.go(location);
    unawaited(router.push(location, extra: extra));
  }

  /// Tells [diagnostics] which screen is open, except those for reporting:
  /// a report is about the screen the user came from.
  static void trackScreens(Diagnostics diagnostics) {
    router.routerDelegate.addListener(() {
      final pattern = currentRoute;
      if (pattern == null || pattern.startsWith(Routes.bugReports)) return;
      diagnostics.onScreen(pattern, router.state.pathParameters);
    });
  }

  /// Pattern of the open screen, like `/my-circles/:circleId`. Null before the
  /// first one.
  static String? get currentRoute =>
      router.routerDelegate.currentConfiguration.isEmpty
      ? null
      : router.state.fullPath;

  // ── Guard: signed in, and allowed to open this screen ────────
  static String? _guard(BuildContext context, GoRouterState state) {
    return RouteAccess.redirect(
      routePattern: state.fullPath,
      signedIn: UserSession.isSignedIn,
      access: UserSession.access,
    );
  }

  // ── Page transitions ─────────────────────────────────────────
  static CustomTransitionPage _fade(GoRouterState state, Widget child) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (_, animation, secondaryAnimation, childWidget) =>
          FadeTransition(opacity: animation, child: childWidget),
    );
  }

  static CustomTransitionPage _slide(GoRouterState state, Widget child) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (_, animation, secondaryAnimation, childWidget) =>
          SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(-1.0, 0.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                ),
            child: childWidget,
          ),
    );
  }
}
