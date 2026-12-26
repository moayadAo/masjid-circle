/// The signed-in user, as far as a request needs to know them.
abstract interface class ApiSession {
  /// Null when nobody is signed in.
  String? get token;

  /// Forgets the user: the server no longer accepts their token.
  Future<void> end();
}
