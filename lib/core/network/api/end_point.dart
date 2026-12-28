/// Every address the app calls, relative to `AppEnv.apiBaseUrl`.
class EndPoint {
  const EndPoint._();

  static const _v1 = 'api/mobile/v1';

  // Session
  static const login = '$_v1/auth/login';
  static const me = '$_v1/auth/me';
  static const logout = '$_v1/auth/logout';

  // Working offline
  static const snapshot = '$_v1/offline/bootstrap';
  static const sync = '$_v1/sync';

  // Circles and students
  static const myCircles = '$_v1/my-circles';
  static String circleStudents(int circleId) =>
      '$_v1/circles/$circleId/students';
  static const studentLookup = '$_v1/students/lookup';
  static String student(int id) => '$_v1/students/$id';

  // Points
  static String studentPoints(int studentId) =>
      '${student(studentId)}/point-transactions';
  static String rewardBudget(int circleId) =>
      '$_v1/circles/$circleId/reward-budget';
  static String rewards(int circleId) => '$_v1/circles/$circleId/rewards';
  static String deductionPreview(int studentId) =>
      '${student(studentId)}/deduction-preview';
  static String studentDeductions(int studentId) =>
      '${student(studentId)}/deductions';
  static String deduction(int id) => '$_v1/deductions/$id';

  // Attendance
  static String circleSessions(int circleId) =>
      '$_v1/circles/$circleId/attendance-sessions';
  static const sessions = '$_v1/attendance-sessions';
  static String session(int id) => '$sessions/$id';
  static String parentsNotice(int sessionId) =>
      '$sessions/$sessionId/parents-notice';
  static String sessionRecords(int id) => '$sessions/$id/records';
  static String attendanceRecord(int id) => '$_v1/attendance-records/$id';

  // Recitations
  static const recitations = '$_v1/recitations';
  static const dailyReport = '$recitations/daily-report';
  static String circleRecitations(int circleId) =>
      '$_v1/circles/$circleId/recitations';
  static String studentRecitations(int studentId) =>
      '$_v1/students/$studentId/recitations';

  // Notifications
  static const notifications = '$_v1/notifications';
  static const readAllNotifications = '$notifications/read-all';
  static String readNotification(String id) => '$notifications/$id/read';
  static const devices = '$_v1/devices';
  static String device(String token) =>
      '$devices/${Uri.encodeComponent(token)}';

  // Problem reports
  static const bugReports = '$_v1/bug-reports';

  // Examiner
  static const _examiner = '$_v1/teacher';
  static const examinerStudents = '$_examiner/students';
  static const studentByBarcode = '$examinerStudents/by-barcode';

  // Exams. A teacher reads those of their own circles, an examiner the mosque's.
  static const circleExams = '$_v1/juz-exams';
  static const mosqueExams = '$_examiner/juz-exams';
  static String mosqueExam(int id) => '$mosqueExams/$id';

  // Reports of the teacher's own circles
  static String circleSummary(int circleId) => '$_v1/circles/$circleId/summary';
  static String circleStudentSummary(int circleId, int studentId) =>
      '$_v1/circles/$circleId/students/$studentId/summary';
}
