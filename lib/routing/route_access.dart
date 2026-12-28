import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/routing/routes.dart';

/// Which screens a user may open, and where they start.
class RouteAccess {
  const RouteAccess._();

  /// Teachers and attendance officers always; others only when they teach a
  /// circle or help in one (an examiner may list circles but has none).
  static bool hasCirclesArea(AccessContext access) =>
      access.hasFeature('mobile_attendance') ||
      hasHelperCircles(access) ||
      (access.hasFeature('mobile_my_circles') && access.circlesCount > 0);

  static bool hasHelperCircles(AccessContext access) =>
      access.hasFeature('mobile_helper_recitation');

  static bool hasExaminerArea(AccessContext access) =>
      access.hasFeature('mobile_examiner');

  static bool hasReports(AccessContext access) =>
      access.hasPermission('index circle reports');

  static bool hasInbox(AccessContext access) =>
      access.hasPermission('index circles');

  static bool hasBugReports(AccessContext access) =>
      access.can('can_report_bugs');

  static bool hasRecitationArea(AccessContext access) =>
      access.hasFeature('mobile_recitation');

  static String homeFor(AccessContext access) {
    if (hasCirclesArea(access)) return Routes.myCircles;
    if (hasExaminerArea(access)) return Routes.examinerHome;
    if (hasRecitationArea(access)) return Routes.generalRecitation;
    return Routes.noAccess;
  }

  /// Screens missing here need only a signed-in user.
  static final Map<String, bool Function(AccessContext)> _rules = {
    Routes.myCircles: hasCirclesArea,
    Routes.circleDetails: hasCirclesArea,
    Routes.attendanceSession: (a) =>
        a.hasFeature('mobile_attendance') || a.can('can_view_attendance'),
    Routes.takeAttendance: (a) => a.can('can_take_attendance'),
    Routes.generalRecitation: hasRecitationArea,
    Routes.generalRecitationMain: hasRecitationArea,
    Routes.recitationForm: (a) =>
        a.can('can_create_recitation') || a.can('can_update_recitation'),
    Routes.helperCircle: hasHelperCircles,
    Routes.studentProfile: (a) => a.hasFeature('mobile_student_profile'),
    Routes.studentExams: (a) =>
        a.hasFeature('mobile_student_profile') &&
        a.hasPermission('index juz exams'),
    Routes.pointsLedger: (a) => a.hasFeature('mobile_student_profile'),
    Routes.rewardGrants: (a) => a.can('can_grant_rewards'),
    Routes.studentReport: hasReports,
    Routes.examinerHome: hasExaminerArea,
    Routes.studentJuzExams: hasExaminerArea,
    Routes.notifications: hasInbox,
    Routes.bugReports: hasBugReports,
    Routes.newBugReport: hasBugReports,
    Routes.syncCenter: (a) => homeFor(a) != Routes.noAccess,
    Routes.examForm: (a) => const [
      'can_create_juz_exam',
      'can_update_juz_exam',
      'can_create_awqaf_exam',
      'can_update_awqaf_exam',
    ].any(a.can),
  };

  static bool allows(String? routePattern, AccessContext access) =>
      _rules[routePattern]?.call(access) ?? true;

  /// Where to send the user instead of [routePattern], or null to let them in.
  static String? redirect({
    required String? routePattern,
    required bool signedIn,
    required AccessContext access,
  }) {
    if (routePattern == Routes.splash) return null;
    if (!signedIn) return routePattern == Routes.login ? null : Routes.login;

    final home = homeFor(access);
    if (routePattern == Routes.login) return home;
    if (routePattern == Routes.noAccess) {
      return home == Routes.noAccess ? null : home;
    }
    return allows(routePattern, access) ? null : home;
  }
}
