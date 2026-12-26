import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the sign-in token is kept between two starts of the app.
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// The phone's own vault: Keychain on iOS, Keystore on Android.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore();

  static const _vault = FlutterSecureStorage();
  static const _key = 'token';

  /// A vault that cannot be opened (after a restore on another phone, say)
  /// means signing in again, not an app that does not start.
  @override
  Future<String?> read() async {
    try {
      return await _vault.read(key: _key);
    } on PlatformException {
      await delete();
      return null;
    }
  }

  @override
  Future<void> write(String token) async {
    try {
      await _vault.write(key: _key, value: token);
    } on PlatformException {
      // The session still works, until the app is closed.
    }
  }

  @override
  Future<void> delete() async {
    try {
      await _vault.delete(key: _key);
    } on PlatformException {
      // Nothing readable is left there anyway.
    }
  }
}
