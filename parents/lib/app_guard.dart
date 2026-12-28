import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/push/push_registration.dart';
import 'package:masjid_core/push/push_source.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/feed/data/feed_event.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/feature/home/home_tab.dart';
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
  final PushRegistration _push = getIt();
  final HomeTabs _tabs = getIt();
  late final AppLifecycleListener _lifecycle;
  late final List<StreamSubscription<Object>> _subscriptions;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _subscriptions = [
      getIt<SessionEvents>().stream.listen(_onSessionEvent),
      getIt<ChildrenRepository>().lost.listen(_onChildLost),
      _push.source.received.listen(_onPush),
      _push.source.opened.listen(_onPushOpened),
    ];
    _session.addListener(_onSession);
    _onSession();
  }

  void _onSession() {
    unawaited(_push.update());
    if (!_session.isSignedIn) {
      _tabs.value = HomeTab.children;
      return _feed.clear();
    }
    unawaited(_feed.refreshUnread());
  }

  void _onResume() {
    if (!_session.isSignedIn) return;
    unawaited(_push.update());
    unawaited(getIt<ChildrenCubit>().load());
    unawaited(_feed.refreshUnread());
  }

  bool get _isOpen => _session.isSignedIn && _session.blockedBecause == null;

  /// Came while the app is on screen: the phone itself shows nothing then.
  void _onPush(PushMessage message) {
    if (!_isOpen) return;
    unawaited(_feed.refreshUnread());
    final title = message.title;
    final overlay = _overlay;
    if (title == null || overlay == null) return;
    AppToast.infoOn(
      overlay,
      title,
      action: (label: 'فتح', onPressed: () => _onPushOpened(message)),
    );
  }

  /// To the part of the child's page it is about, or to the news.
  void _onPushOpened(PushMessage message) {
    if (!_isOpen) return;
    final eventId = message.id('event_id');
    if (eventId != null) unawaited(_feed.read(eventId));
    final location = Routes.event(
      FeedKind.parse(message.kind),
      message.id('student_id'),
    );
    if (location != null && message.kind != 'summary') {
      unawaited(widget.router.push(location));
    } else {
      widget.router.go(Routes.home);
      _tabs.value = HomeTab.news;
    }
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

  OverlayState? get _overlay =>
      widget.router.routerDelegate.navigatorKey.currentState?.overlay;

  void _say(String message) {
    final overlay = _overlay;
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
