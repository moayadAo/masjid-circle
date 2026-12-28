import 'package:masjid_core/env/app_env.dart';

/// Pages of the server for people, opened in the browser.
abstract final class WebPages {
  static Uri get privacy => Uri.parse('${AppEnv.apiBaseUrl}privacy/parents');
}
