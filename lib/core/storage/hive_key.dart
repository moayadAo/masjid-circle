class HiveKey {
  static const String token = 'token';
  static const String userId = 'user_id';
  static const String userName = 'user_name';

  /// Permissions, abilities, features and the active cycle, as JSON.
  static const String access = 'access';

  // Written by versions up to 1.5.1. Only cleared now.
  static const String cycleId = 'cycle_id';
  static const String userRole = 'role';

  /// Everything that belongs to the signed-in user.
  static const List<String> session = [
    token,
    userId,
    userName,
    access,
    cycleId,
    userRole,
  ];
}
