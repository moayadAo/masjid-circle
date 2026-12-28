/// The addresses of the parents' API, after `AppEnv.apiBaseUrl`.
abstract final class EndPoint {
  static const _base = 'api/guardian/v1';

  static const register = '$_base/auth/register';
  static const login = '$_base/auth/login';
  static const link = '$_base/auth/link';
  static const logout = '$_base/auth/logout';
  static const me = '$_base/auth/me';
  static const deleteAccount = '$_base/auth/delete-account';

  static const devices = '$_base/devices';
  static String device(String token) =>
      '$devices/${Uri.encodeComponent(token)}';
  static const preferences = '$_base/notification-preferences';

  static const children = '$_base/children';
  static String summary(int childId) => '$children/$childId/summary';
  static String attendance(int childId) => '$children/$childId/attendance';
  static String recitations(int childId) => '$children/$childId/recitations';
  static String exams(int childId) => '$children/$childId/juz-exams';
  static String points(int childId) => '$children/$childId/points';

  static const feed = '$_base/feed';
  static String readEvent(int id) => '$feed/$id/read';
  static const readAllEvents = '$feed/read-all';
}
