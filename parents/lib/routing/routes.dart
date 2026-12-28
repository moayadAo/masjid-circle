import 'package:masjid_parents/feature/children/presentation/child_tab.dart';
import 'package:masjid_parents/feature/feed/data/feed_event.dart';

abstract final class Routes {
  static const home = '/';
  static const login = '/login';
  static const register = '/register';
  static const link = '/link';
  static const blocked = '/blocked';
  static const deleteAccount = '/delete-account';
  static const notificationSettings = '/notification-settings';
  static const childPattern = '/child/:id';

  static String child(int id, [ChildTab tab = ChildTab.summary]) =>
      '/child/$id?tab=${tab.name}';

  /// The part of the child's page [kind] is about. Null for a message, which
  /// is all there is to read.
  static String? event(FeedKind kind, int? childId) {
    final tab = switch (kind) {
      FeedKind.absence ||
      FeedKind.late ||
      FeedKind.attendanceCorrected => ChildTab.attendance,
      FeedKind.recitation => ChildTab.recitations,
      FeedKind.exam => ChildTab.exams,
      FeedKind.points => ChildTab.points,
      FeedKind.other => ChildTab.summary,
      FeedKind.announcement => null,
    };
    return tab == null || childId == null ? null : child(childId, tab);
  }

  /// [path] with a scanned or received code, to be filled in there.
  static String withCode(String path, String? code) =>
      code == null ? path : '$path?code=$code';
}
