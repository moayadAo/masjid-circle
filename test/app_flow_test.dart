import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/app.dart';
import 'package:masjid/core/di/register_blocs.dart';
import 'package:masjid/core/di/register_services.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/routing/app_router.dart';

import 'support/harness.dart';

/// The whole app over a fake server: sign in, start screen, 401 and 403.
void main() {
  late Map<String, dynamic> me;
  late Map<String, Future<ResponseBody> Function()> routes;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await UserSession.clear();
    me = fixture('login_main_teacher');
    routes = {};
    final net = fakeApi((request) async {
      for (final route in routes.entries) {
        if (request.path.endsWith(route.key)) return route.value();
      }
      if (request.path.endsWith('/auth/me')) return FakeServer.json(200, me);
      if (request.path.endsWith('/auth/login')) {
        return FakeServer.json(200, me);
      }
      return FakeServer.json(200, {
        'data': [],
        'meta': {
          'pagination': {
            'current_page': 1,
            'per_page': 15,
            'total': 0,
            'last_page': 1,
            'pages_count': 1,
            'has_next_page': false,
          },
        },
      });
    });
    getIt
      ..registerSingleton<SessionEvents>(net.events)
      ..registerSingleton<ApiConsumer>(net.api);
    registerServices(getIt);
    registerBlocs(getIt);
  });

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AppRouter.router.go(Routes.splash);
    await tester.pumpWidget(const App());
    await settle(tester);
  }

  Future<void> stop(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4)); // toast timers
  }

  String? route() => AppRouter.router.state.fullPath;

  testWidgets('no session opens login, and login opens the home', (
    tester,
  ) async {
    await start(tester);
    expect(route(), Routes.login);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user');
    await tester.enterText(fields.at(1), 'pass');
    final button = find.byType(ElevatedButton).first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle(tester);
    expect(route(), Routes.myCircles);
    expect(UserSession.token, 'test-token');
    expect(find.text('التسميع'), findsOneWidget);
    expect(find.text('الاختبارات'), findsNothing);
    await stop(tester);
  });

  testWidgets('no active cycle is an empty screen, not an error', (
    tester,
  ) async {
    (me['data'] as Map)['active_cycle'] = null;
    await tester.runAsync(signIn);
    await start(tester);
    expect(route(), Routes.myCircles);
    expect(find.text('لا توجد دورة فعّالة حاليًا'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('an examiner starts at the exams and cannot open circles', (
    tester,
  ) async {
    me = fixture('login_examiner');
    await tester.runAsync(signIn);
    await start(tester);
    expect(route(), Routes.examinerHome);
    AppRouter.router.go(Routes.myCircles);
    await settle(tester);
    expect(route(), Routes.examinerHome);
    await stop(tester);
  });

  testWidgets('an account without mobile rights sees the reason', (
    tester,
  ) async {
    routes['/auth/me'] = () async => FakeServer.error(
      403,
      'هذا الحساب للوحة فقط',
      code: 'mobile_access_denied',
    );
    await tester.runAsync(signIn);
    await start(tester);
    expect(route(), Routes.noAccess);
    expect(find.text('هذا الحساب للوحة فقط'), findsOneWidget);
    expect(find.text('تسجيل الخروج'), findsOneWidget);
    await stop(tester);
  });

  testWidgets('an expired token goes to login', (tester) async {
    routes['/my-circles'] = () async =>
        FakeServer.error(401, 'انتهت', code: 'unauthenticated');
    await tester.runAsync(signIn);
    await start(tester);
    expect(route(), Routes.login);
    expect(UserSession.isSignedIn, isFalse);
    await stop(tester);
  });

  testWidgets('a refused screen shows the message and keeps the session', (
    tester,
  ) async {
    routes['/my-circles'] = () async =>
        FakeServer.error(403, 'لا تملك صلاحية', code: 'forbidden');
    await tester.runAsync(signIn);
    await start(tester);
    expect(route(), Routes.myCircles);
    expect(find.text('لا تملك صلاحية'), findsOneWidget);
    expect(UserSession.isSignedIn, isTrue);
    await stop(tester);
  });

  testWidgets('an attendance officer has no recitation anywhere', (
    tester,
  ) async {
    me = fixture('login_attendance_officer');
    routes['/circles/1/students'] = () async =>
        FakeServer.json(200, fixture('circle_students'));
    await tester.runAsync(signIn);
    await start(tester);
    expect(find.text('التسميع'), findsNothing);
    unawaited(AppRouter.router.push('/my-circles/1', extra: 'النور'));
    await settle(tester);
    expect(find.text('جلسات الحضور'), findsOneWidget);
    expect(find.text('تسميع'), findsNothing);
    expect(find.text('إضافة جلسة حضور'), findsOneWidget);
    await tester.tap(find.text('الطلاب'));
    await settle(tester);
    expect(find.text('أنس الخطيب'), findsOneWidget);
    expect(find.byTooltip('تسجيل تسميع'), findsNothing);
    await stop(tester);
  });
}
