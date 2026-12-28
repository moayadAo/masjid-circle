import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/app.dart';
import 'package:masjid/core/di/register_blocs.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/bug_report/data/model/bug_report_draft.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/push/push_source.dart';

import 'support/harness.dart';
import 'support/offline.dart';

/// The whole app over a fake server: sign in, start screen, 401 and 403.
void main() {
  late Map<String, dynamic> me;
  late Map<String, Future<ResponseBody> Function()> routes;
  late FakePhone phone;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await UserSession.clear();
    me = fixture('login_main_teacher');
    routes = {};
    phone = FakePhone(currentUserId: () => UserSession.userId);
    phone.answer = (request) async {
      for (final route in routes.entries) {
        if (request.path.endsWith(route.key)) return route.value();
      }
      if (request.path.endsWith('/auth/me')) return FakeServer.json(200, me);
      if (request.path.endsWith('/auth/login')) {
        return FakeServer.json(200, me);
      }
      if (request.path.endsWith('/bootstrap')) {
        return FakeServer.json(200, fixture('snapshot'));
      }
      if (request.path.endsWith('/sync')) return FakePhone.applyAll(request);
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
    };
    getIt.registerSingleton<SessionEvents>(phone.net.events);
    phone.install();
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
    await during(tester, phone.dispose);
    await tester.pump();
  }

  /// Lets requests finish while a toast is still on screen.
  Future<void> settleBriefly(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  Future<void> openSignOut(WidgetTester tester) async {
    await tester.tap(find.byTooltip('المزيد'));
    await settle(tester);
    await tester.tap(find.text('تسجيل الخروج'));
    await settle(tester);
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
    final button = find.byType(FilledButton).first;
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
    final empty = fixture('snapshot');
    (empty['data'] as Map)
      ..['active_cycle'] = null
      ..['circles'] = [];
    routes['/bootstrap'] = () async => FakeServer.json(200, empty);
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
    routes['/bootstrap'] = () async =>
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
    routes['/bootstrap'] = () async =>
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
    await tester.tap(find.text('أنس الخطيب'));
    await settle(tester);
    expect(route(), Routes.studentProfile);
    await stop(tester);
  });

  group('without a connection', () {
    testWidgets('the app opens on the copy it has', (tester) async {
      await tester.runAsync(signIn);
      await tester.runAsync(phone.engine.refresh);
      phone.offline = true;
      await start(tester);
      expect(route(), Routes.myCircles);
      expect(find.text('حلقة النور'), findsOneWidget);
      expect(find.textContaining('أنت غير متصل'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('signing out warns about unsent work and can send it first', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await start(tester);
      phone.offline = true;
      await during(
        tester,
        () => phone.engine.save(
          const [
            NewOp(
              type: OpType.recitationCreate,
              entityId: 'a',
              payload: {'client_uuid': 'a'},
            ),
          ],
          write: (_) async {},
          undo: (_) async {},
        ),
      );

      await openSignOut(tester);
      expect(find.textContaining('عملية واحدة لم تُرسل'), findsOneWidget);
      await tester.tap(find.text('مزامنة ثم خروج'));
      await settle(tester);
      expect(UserSession.isSignedIn, isTrue, reason: 'nothing was sent');
      expect(find.textContaining('لم تُرسل كل العمليات'), findsOneWidget);

      phone.offline = false;
      await tester.tap(find.text('مزامنة ثم خروج'));
      await settle(tester);
      expect(route(), Routes.login);
      expect(phone.sent.last.single['type'], 'recitation.create');
      expect(phone.deleted, [2]);
      await stop(tester);
    });

    testWidgets('signing out works, and removes what the phone kept', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await start(tester);
      phone.offline = true;
      await openSignOut(tester);
      await tester.tap(find.widgetWithText(TextButton, 'تسجيل الخروج'));
      await settle(tester);
      expect(route(), Routes.login);
      expect(UserSession.isSignedIn, isFalse);
      expect(phone.deleted, [2]);
      await stop(tester);
    });
  });

  group('reporting a problem', () {
    void allowReports() =>
        ((me['data'] as Map)['abilities'] as Map)['can_report_bugs'] = true;

    testWidgets('names the screen it is about, without ids', (tester) async {
      allowReports();
      AppRouter.trackScreens(phone.diagnostics);
      await tester.runAsync(signIn);
      await start(tester);
      unawaited(AppRouter.router.push(Routes.circleDetailsPath(1)));
      await settle(tester);
      unawaited(AppRouter.router.push(Routes.newBugReport));
      await settle(tester);
      expect(route(), Routes.newBugReport);

      final about = await phone.diagnostics.snapshot();
      expect((about.screen, about.circleId), (Routes.circleDetails, 1));

      AppRouter.router.pop();
      await settle(tester);
      AppRouter.router.pop();
      await settle(tester);
      final home = await phone.diagnostics.snapshot();
      expect((home.screen, home.circleId), (Routes.myCircles, null));
      await stop(tester);
    });

    testWidgets('one that waits goes out when the connection is back', (
      tester,
    ) async {
      allowReports();
      routes['/bug-reports'] = () async =>
          FakeServer.json(201, fixture('bug_report_sent'));
      await tester.runAsync(signIn);
      await start(tester);
      phone.offline = true;
      phone.connection.add(false);
      await settle(tester);
      final reports = getIt<BugReportsRepository>();
      final about = await phone.diagnostics.snapshot();
      await during(
        tester,
        () => reports.keep(
          BugReportDraft.about(about)
              .edited(description: 'لا يفتح التطبيق الحلقة')
              .waiting(waiting: true),
        ),
      );

      phone.offline = false;
      phone.connection.add(true);
      await settleBriefly(tester);
      expect(find.textContaining('أُرسل بلاغك المؤجل'), findsOneWidget);
      expect(await during(tester, reports.draft), isNull);
      await stop(tester);
    });
  });

  group('notifications', () {
    late List<String> calls;

    setUp(() {
      calls = [];
      final others = phone.answer;
      phone.push.address = 'phone-1';
      phone.answer = (request) async {
        final path = request.path;
        if (path.contains('/devices') ||
            path.contains('/notifications') ||
            path.endsWith('/logout')) {
          calls.add('${request.method} ${path.split('/v1/').last}');
        }
        if (path.endsWith('/notifications')) {
          return FakeServer.json(200, fixture('notifications'));
        }
        return others(request);
      };
    });

    testWidgets('the phone is registered, and taken off before signing out', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await start(tester);
      expect(calls, containsAllInOrder(['POST devices']));
      expect(find.text('4'), findsOneWidget, reason: 'the bell');

      calls.clear();
      await openSignOut(tester);
      await tester.tap(find.widgetWithText(TextButton, 'تسجيل الخروج'));
      await settle(tester);
      expect(route(), Routes.login);
      expect(calls, ['DELETE devices/phone-1', 'POST auth/logout']);
      expect(phone.push.forgotten, 1);
      expect(getIt<NotificationsRepository>().unread.value, 0);
      await stop(tester);
    });

    testWidgets('a pressed one opens the student once the app is ready', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      final slow = Completer<void>();
      routes['/auth/me'] = () async {
        await slow.future;
        return FakeServer.json(200, me);
      };
      await start(tester);
      expect(route(), Routes.splash);
      phone.push.pressed.add(
        const PushMessage(data: {'kind': 'recitation', 'student_id': '1'}),
      );
      await settle(tester);
      expect(route(), Routes.splash);

      slow.complete();
      await settle(tester);
      expect(route(), Routes.studentProfile);
      AppRouter.router.pop();
      await settle(tester);
      expect(route(), Routes.myCircles);
      await stop(tester);
    });

    testWidgets('a reminder opens the marks of its day at once', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await start(tester);
      phone.push.pressed.add(
        const PushMessage(
          data: {
            'kind': 'attendance_reminder',
            'circle_id': '1',
            'date': '2026-12-24',
          },
        ),
      );
      await settle(tester);
      expect(route(), Routes.attendanceSession);
      expect(find.text('حفظ الحضور'), findsOneWidget);
      AppRouter.router.pop();
      await settle(tester);
      expect(route(), Routes.myCircles);
      await stop(tester);
    });

    testWidgets('a reminder about a circle that is gone says so', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await start(tester);
      phone.push.pressed.add(
        const PushMessage(
          data: {'kind': 'attendance_reminder', 'circle_id': '77'},
        ),
      );
      await settle(tester);
      expect(route(), Routes.takeAttendance);
      expect(find.text('لا يوجد طلاب في هذه الحلقة'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('one that comes while the app is open can be opened', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await start(tester);
      calls.clear();
      phone.push.arriving.add(
        const PushMessage(
          title: '3 تسميعات جديدة',
          data: {'kind': 'summary', 'count': '3'},
        ),
      );
      await settleBriefly(tester);
      expect(find.text('3 تسميعات جديدة'), findsOneWidget);
      expect(calls, ['GET notifications']);
      await tester.tap(find.text('فتح'));
      await settle(tester);
      expect(route(), Routes.notifications);
      await stop(tester);
    });

    testWidgets('nothing opens at the login screen', (tester) async {
      await start(tester);
      phone.push.pressed.add(const PushMessage());
      await settle(tester);
      expect(route(), Routes.login);
      expect(calls, isEmpty);
      await stop(tester);
    });
  });
}
