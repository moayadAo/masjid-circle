/// Which server this build talks to. Chosen when building, never in code:
///
/// ```bash
/// flutter run --dart-define-from-file=env/staging.json
/// ```
///
/// Without a file the app talks to production, so a store build can never
/// point at a test server by mistake.
class AppEnv {
  const AppEnv._();

  static const _production = 'https://alzahraa-api.cronica-co.com/';

  static const name = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );
  static const bool isProduction = name == 'production';

  static const _url = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _production,
  );

  /// Always ends with a slash.
  static String get apiBaseUrl => withSlash(_url);

  /// Null when the settings are usable, otherwise what is wrong with them.
  static String? get problem => check(name: name, url: _url);

  static String withSlash(String url) => url.endsWith('/') ? url : '$url/';

  static String? check({required String name, required String url}) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'API_BASE_URL is not a full address: "$url"';
    }
    final isLive = withSlash(url) == _production;
    if (name != 'production' && isLive) {
      return 'APP_ENV is "$name" but API_BASE_URL is the production server';
    }
    if (name == 'production' && !isLive) {
      return 'APP_ENV is "production" but API_BASE_URL is another server';
    }
    return null;
  }
}
