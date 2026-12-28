import 'package:go_router/go_router.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/presentation/blocked_page.dart';
import 'package:masjid_parents/feature/account/presentation/delete_account_page.dart';
import 'package:masjid_parents/feature/account/presentation/link_page.dart';
import 'package:masjid_parents/feature/account/presentation/login_page.dart';
import 'package:masjid_parents/feature/account/presentation/register_page.dart';
import 'package:masjid_parents/feature/children/presentation/child_page.dart';
import 'package:masjid_parents/feature/children/presentation/child_tab.dart';
import 'package:masjid_parents/feature/home/home_page.dart';
import 'package:masjid_parents/feature/settings/presentation/notification_settings_page.dart';
import 'package:masjid_parents/routing/routes.dart';

GoRouter buildRouter(GuardianSession session) => GoRouter(
  refreshListenable: session,
  redirect: (_, state) => redirectFor(session, state.uri),
  onException: (_, _, router) => router.go(Routes.home),
  routes: [
    GoRoute(path: Routes.home, builder: (_, _) => const HomePage()),
    GoRoute(
      path: Routes.login,
      builder: (_, state) => LoginPage(code: _codeIn(state.uri)),
    ),
    GoRoute(
      path: Routes.register,
      builder: (_, state) => RegisterPage(code: _codeIn(state.uri)),
    ),
    GoRoute(
      path: Routes.link,
      builder: (_, state) => LinkPage(code: _codeIn(state.uri)),
    ),
    GoRoute(
      path: Routes.deleteAccount,
      builder: (_, _) => const DeleteAccountPage(),
    ),
    GoRoute(
      path: Routes.notificationSettings,
      builder: (_, _) => const NotificationSettingsPage(),
    ),
    GoRoute(path: Routes.blocked, builder: (_, _) => const BlockedPage()),
    GoRoute(
      path: Routes.childPattern,
      builder: (_, state) => ChildPage(
        childId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        tab: ChildTab.named(state.uri.queryParameters['tab']),
      ),
    ),
  ],
);

String? _codeIn(Uri uri) => uri.queryParameters['code'];

/// Where to go instead of [uri], or null to stay.
String? redirectFor(GuardianSession session, Uri uri) {
  final code = _codeIn(uri);
  // `masjidparents://link?code=…` arrives with its host, or, when it started
  // the app, as `/?code=…`.
  final isLink =
      code != null && (uri.hasScheme || uri.path.isEmpty || uri.path == '/');
  final isPublic = uri.path == Routes.login || uri.path == Routes.register;

  if (!session.isSignedIn) {
    if (isLink) return Routes.withCode(Routes.register, code);
    return isPublic && !uri.hasScheme ? null : Routes.login;
  }
  if (session.blockedBecause != null) {
    return uri.path == Routes.blocked ? null : Routes.blocked;
  }
  if (isLink) return Routes.withCode(Routes.link, code);
  // Came with a card, but already had an account: the card is next.
  if (uri.path == Routes.login && code != null) {
    return Routes.withCode(Routes.link, code);
  }
  return isPublic || uri.path == Routes.blocked ? Routes.home : null;
}
