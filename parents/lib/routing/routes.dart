import 'package:masjid_parents/feature/children/presentation/child_tab.dart';

abstract final class Routes {
  static const home = '/';
  static const login = '/login';
  static const register = '/register';
  static const link = '/link';
  static const blocked = '/blocked';
  static const childPattern = '/child/:id';

  static String child(int id, [ChildTab tab = ChildTab.summary]) =>
      '/child/$id?tab=${tab.name}';

  /// [path] with a scanned or received code, to be filled in there.
  static String withCode(String path, String? code) =>
      code == null ? path : '$path?code=$code';
}
