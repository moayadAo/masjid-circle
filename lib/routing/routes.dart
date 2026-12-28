class Routes {
  // Auth
  static const splash = '/';
  static const login = '/login';
  static const noAccess = '/no-access';

  // Main Teacher
  static const generalRecitation = '/general-recitation';
  static const generalRecitationMain = '/general-recitation-main';
  static const recitationForm = '/recitation-form';
  static const myCircles = '/my-circles';
  static const circleDetails = '/my-circles/:circleId';
  static const helperCircle = '/helper-circles/:circleId';
  static const attendanceSession = '/attendance-session/:sessionId';

  /// Opens the attendance of a day, or begins it: what a reminder leads to.
  static const takeAttendance = '/take-attendance/:circleId';
  static String takeAttendancePath(int circleId, {String? date}) =>
      '/take-attendance/$circleId${date == null ? '' : '?date=$date'}';

  // Helpers
  static String circleDetailsPath(int circleId, {String? tab}) =>
      '/my-circles/$circleId${tab == null ? '' : '?tab=$tab'}';

  static String helperCirclePath(int circleId) => '/helper-circles/$circleId';

  static String attendanceSessionPath(String localId) =>
      '/attendance-session/$localId';

  static const studentProfile = '/student/:studentId';
  static String studentProfilePath(int studentId) => '/student/$studentId';

  static const studentExams = '/student/:studentId/exams';
  static String studentExamsPath(int studentId) => '/student/$studentId/exams';

  // Points
  static const pointsLedger = '/student/:studentId/points';
  static String pointsLedgerPath(int studentId) => '/student/$studentId/points';
  static const rewardGrants = '/circles/:circleId/rewards';
  static String rewardGrantsPath(int circleId) => '/circles/$circleId/rewards';

  // Reports
  static const studentReport = '/circles/:circleId/students/:studentId/report';
  static String studentReportPath(int circleId, int studentId) =>
      '/circles/$circleId/students/$studentId/report';

  // Saves on their way to the server
  static const syncCenter = '/sync-center';

  static const notifications = '/notifications';

  // Problem reports
  static const bugReports = '/bug-reports';
  static const newBugReport = '/bug-reports/new';

  // Examiner
  static const examinerHome = '/examiner-home';
  static const studentJuzExams = '/examiner-students/:studentId/juz-exams';
  static const examForm = '/exam-form';
}
