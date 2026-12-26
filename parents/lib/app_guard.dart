import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/routing/routes.dart';

/// What happens outside of any screen: the session ends, the account is
/// stopped, a child is no longer linked, or the app comes back to the front.
class AppGuard extends StatefulWidget {
  const AppGuard({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  State<AppGuard> createState() => _AppGuardState();
}

class _AppGuardState extends State<AppGuard> {
  final GuardianSession _session = getIt();
  final FeedRepository _feed = getIt();
  late final AppLifecycleListener _lifecycle;
  late final List<StreamSubscription<Object>> _subscriptions;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _subscriptions = [
      getIt<SessionEvents>().stream.listen(_onSessionEvent),
      getIt<ChildrenRepository>().lost.listen(_onChildLost),
    ];
    _session.addListener(_onSession);
    _onSession();
  }

  void _onSession() {
    if (!_session.isSignedIn) return _feed.clear();
    unawaited(_feed.refreshUnread());
  }

  void _onResume() {
    if (!_session.isSignedIn) return;
    unawaited(getIt<ChildrenCubit>().load());
    unawaited(_feed.refreshUnread());
  }

  void _onSessionEvent(SessionEvent event) {
    switch (event) {
      case SessionExpired():
        _say('انتهت الجلسة. سجّل الدخول مرة أخرى.');
      case AccessDenied(:final failure):
        if (failure.blocksApp) _session.block(failure.message);
    }
  }

  /// The list of children loads itself again.
  void _onChildLost(int childId) {
    _say('لم يعد لديك وصول لهذا الطالب');
    widget.router.go(Routes.home);
  }

  void _say(String message) {
    final overlay =
        widget.router.routerDelegate.navigatorKey.currentState?.overlay;
    if (overlay != null) AppToast.warningOn(overlay, message);
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
