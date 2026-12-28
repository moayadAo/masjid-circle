import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/notifications/data/model/app_notification.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/feature/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:masjid/feature/notifications/presentation/pages/notifications_page.dart';
import 'package:masjid/feature/notifications/widgets/notification_bell.dart';
import 'package:masjid/feature/notifications/widgets/notification_card.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/push/firebase_push.dart';
import 'package:masjid_core/push/push_env.dart';
import 'package:masjid_core/push/push_registration.dart';
import 'package:masjid_core/push/push_source.dart';

import '../support/harness.dart';
import '../support/offline.dart';

AccessContext _access({bool exams = true, bool profile = true}) =>
    AccessContext(
      abilities: teacherAccess.abilities,
      features: {...teacherAccess.features, 'mobile_student_profile': profile},
      permissions: ['index circles', if (exams) 'index juz exams'],
      circlesCount: 1,
      cycleId: 2,
    );

void main() {
  late FakePhone phone;
  late Map<String, dynamic> inbox;
  late FutureOr<ResponseBody> Function(RequestOptions) answer;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn(_access());
    phone = FakePhone()..install();
    inbox = fixture('notifications');
    answer = (request) => switch (request.path.split('/v1/').last) {
      'notifications' => FakeServer.json(200, inbox),
      'notifications/read-all' => FakeServer.json(200, {
        'data': {'unread_count': 0},
      }),
      'devices' => FakeServer.json(201, {'data': <String, Object>{}}),
      _ => FakeServer.json(200, fixture('notification_read')),
    };
    phone.answer = (request) async => answer(request);
  });

  NotificationsRepository repository() => getIt<NotificationsRepository>();
  PushRegistration registration() => getIt<PushRegistration>();
  List<String> calls() => [
    for (final r in phone.net.server.requests)
      '${r.method} ${r.path.split('/v1/').last}',
  ];
  Map<String, dynamic> row(int i) =>
      (inbox['data'] as List)[i] as Map<String, dynamic>;

  group('what a notification leads to', () {
    test('by its kind and by what the user may open', () {
      for (final (kind, access, location) in [
        ('recitation', _access(), '/student/1'),
        ('juz_exam', _access(), '/student/1/exams'),
        ('awqaf_exam', _access(), '/student/1/exams'),
        ('juz_exam', _access(exams: false), '/student/1'),
        ('added_later', _access(), '/student/1'),
        ('recitation', _access(profile: false), null),
      ]) {
        final n = AppNotification.fromJson({...row(0), 'kind': kind});
        expect(n.target.locationFor(access), location, reason: kind);
      }
    });

    test('a kind added later, without a student, still has its text', () {
      final n = AppNotification.fromJson(const {
        'id': 'a',
        'kind': 'news',
        'title': 'خبر',
        'body': 'نص',
        'data': {'kind': 'news'},
      });
      expect(n.kind, NotificationKind.other);
      expect(n.title, 'خبر');
      expect(n.target.locationFor(_access()), isNull);
    });

    test('a push carries text only', () {
      for (final (data, location) in const [
        ({'kind': 'awqaf_exam', 'student_id': '7'}, '/student/7/exams'),
        ({'kind': 'summary', 'count': '4'}, null),
        ({'kind': 'announcement', 'notification_id': 'x'}, null),
        (
          {'kind': 'attendance_reminder', 'circle_id': '1'},
          '/take-attendance/1',
        ),
        (
          {
            'kind': 'attendance_reminder',
            'circle_id': '1',
            'date': '2026-12-23',
          },
          '/take-attendance/1?date=2026-12-23',
        ),
        ({'kind': 'circle_assigned', 'circle_id': '1'}, '/my-circles'),
        ({'kind': 'helper_granted'}, '/my-circles'),
      ]) {
        final target = NotificationTarget.ofPush(PushMessage(data: data));
        expect(target.locationFor(_access()), location, reason: '$data');
      }
    });

    test('a reminder leads nowhere for someone who takes no attendance', () {
      const target = NotificationTarget(
        kind: NotificationKind.attendanceReminder,
        circleId: 1,
      );
      expect(target.locationFor(examinerAccess), isNull);
    });

    test('the inbox needs its permission', () {
      expect(RouteAccess.allows(Routes.notifications, _access()), isTrue);
      expect(RouteAccess.allows(Routes.notifications, teacherAccess), isFalse);
    });
  });

  group('the inbox', () {
    tearDown(() => phone.dispose());

    test('every answer brings the number of unread ones', () async {
      await repository().inbox(page: 1);
      expect(repository().unread.value, 4);
      await repository().read('x');
      expect(repository().unread.value, 3);
      phone.offline = true;
      await repository().refreshUnread();
      expect(repository().unread.value, 3, reason: 'not known is not zero');
      phone.offline = false;
      await repository().readAll();
      expect(repository().unread.value, 0);
    });

    test('a late answer does not show the last user\'s number', () async {
      final gate = Completer<void>();
      final normal = answer;
      answer = (request) async {
        await gate.future;
        return normal(request);
      };
      final asking = repository().refreshUnread();
      await UserSession.start(
        token: 'other',
        userId: 3,
        name: 'سامر',
        access: _access(),
      );
      gate.complete();
      await asking;
      expect(repository().unread.value, 0);
    });

    test('reading marks at once and tells the server once', () async {
      final cubit = NotificationsCubit(repository: repository());
      await cubit.load();
      final first = cubit.state.items!.first;
      final reading = cubit.read(first);
      expect(cubit.state.items!.first.isRead, isTrue);
      await cubit.read(first);
      await reading;
      expect(calls().where((c) => c.startsWith('POST')), [
        'POST notifications/${first.id}/read',
      ]);
      await cubit.close();
    });

    test(
      'one the server did not hear about is unread when asked again',
      () async {
        final cubit = NotificationsCubit(repository: repository());
        await cubit.load();
        phone.offline = true;
        await cubit.read(cubit.state.items!.first);
        phone.offline = false;
        await cubit.refresh();
        expect(cubit.state.items!.first.isRead, isFalse);
        await cubit.close();
      },
    );

    test('reading all, or why it did not work', () async {
      final cubit = NotificationsCubit(repository: repository());
      await cubit.load();
      phone.offline = true;
      expect(await cubit.readAll(), isA<OfflineFailure>());
      expect(cubit.state.items!.any((n) => n.isRead), isFalse);
      phone.offline = false;
      expect(await cubit.readAll(), isNull);
      expect(cubit.state.items!.every((n) => n.isRead), isTrue);
      await cubit.close();
    });
  });

  group('whose phone this is', () {
    tearDown(() => phone.dispose());

    Iterable<String> devices() => calls().where((c) => c.contains('devices'));

    test(
      'is told once per session, and again when the address changes',
      () async {
        phone.push.address = 'a:1';
        await registration().update();
        await registration().update();
        expect(devices(), ['POST devices']);
        expect(phone.net.server.requests.last.data, {
          'provider': 'fcm',
          'platform': 'android',
          'token': 'a:1',
        });
        phone.push.tokens.add('a:2');
        await pumpEventQueue();
        expect(devices(), hasLength(2));
        await registration().remove();
        expect(devices().last, 'DELETE devices/a%3A2');
      },
    );

    test('is told later when it did not work the first time', () async {
      phone.push.address = 'a';
      phone.offline = true;
      await registration().update();
      phone.offline = false;
      await registration().update();
      await registration().update();
      expect(devices(), hasLength(2));
    });

    test('without the user\'s permission nothing is sent', () async {
      await registration().update();
      expect(devices(), isEmpty);
    });

    test('without the right to an inbox nothing is sent', () async {
      await signIn();
      phone.push.address = 'a';
      await registration().update();
      expect(devices(), isEmpty);
    });

    test(
      'signing out without a connection makes the address useless',
      () async {
        phone.push.address = 'a';
        await registration().update();
        phone.offline = true;
        await registration().remove();
        expect(phone.push.forgotten, 1);
      },
    );

    test(
      'an address that changes while signing out is not registered',
      () async {
        phone.push.address = 'a';
        await registration().update();
        await registration().remove();
        phone.push.tokens.add('b');
        await registration().update();
        await pumpEventQueue();
        expect(devices(), ['POST devices', 'DELETE devices/a']);
      },
    );

    test('a session that ended by itself leaves no address behind', () async {
      phone.push.address = 'a';
      await registration().update();
      await UserSession.clear();
      await registration().update();
      await registration().update();
      expect(phone.push.forgotten, 1);
      expect(devices(), ['POST devices']);
    });

    test('the next user is registered on the same phone', () async {
      phone.push.address = 'a';
      await registration().update();
      await registration().remove();
      await UserSession.clear();
      await registration().update();
      await UserSession.start(
        token: 'other',
        userId: 3,
        name: 'سامر',
        access: _access(),
      );
      await registration().update();
      expect(devices(), ['POST devices', 'DELETE devices/a', 'POST devices']);
    });

    test('a build without settings has no push, and works', () async {
      expect(PushEnv.current, isNull);
      final source = await FirebasePush.connect(PushEnv.current);
      expect(source, isA<NoPush>());
      expect(await source.token(), isNull);
      const half = PushEnv(
        projectId: 'p',
        senderId: '',
        apiKey: 'k',
        appId: 'a',
      );
      expect(half.isComplete, isFalse);
    });
  });

  group('screens', () {
    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    testWidgets('a deleted one cannot be opened, the others can', (
      tester,
    ) async {
      row(0)
        ..['revoked_at'] = '2026-12-24T15:00:00+00:00'
        ..['read_at'] = '2026-12-24T15:00:00+00:00';
      await pumpScreen(tester, const NotificationsPage());
      await settle(tester);
      final cards = tester.widgetList<NotificationCard>(
        find.byType(NotificationCard),
      );
      expect(cards.map((c) => c.onTap != null), [false, true, true, true]);
      expect(find.textContaining('حُذف السجل'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('unread only, then all read', (tester) async {
      await pumpScreen(tester, const NotificationsPage());
      await settle(tester);
      await tester.tap(find.text('غير المقروءة'));
      await settle(tester);
      expect(
        phone.net.server.requests.last.queryParameters,
        containsPair('unread', 1),
      );
      await tester.tap(find.text('تحديد الكل كمقروء'));
      await settle(tester);
      expect(calls().last, 'POST notifications/read-all');
      expect(find.bySemanticsLabel(RegExp('غير مقروء\$')), findsNothing);
      await stop(tester);
    });

    testWidgets('no notifications, and no connection', (tester) async {
      inbox['data'] = <Object>[];
      await pumpScreen(tester, const NotificationsPage());
      await settle(tester);
      expect(find.textContaining('لا إشعارات بعد'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      phone.offline = true;
      await pumpScreen(tester, const NotificationsPage());
      await settle(tester);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('large text fits', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpScreen(tester, const NotificationsPage());
      await settle(tester);
      expect(tester.takeException(), isNull);
      await stop(tester);
    });

    testWidgets('the bell counts, up to 99', (tester) async {
      inbox['meta'] = {'unread_count': 120};
      await during(tester, () => repository().refreshUnread());
      await pumpScreen(tester, const NotificationBell());
      expect(find.text('99+'), findsOneWidget);
      await during(tester, signIn);
      await tester.pump();
      expect(find.byType(IconButton), findsNothing, reason: 'no permission');
      await stop(tester);
    });
  });
}
