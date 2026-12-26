import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/data_source/remote/auth_service.dart';
import 'package:masjid/feature/auth/session/session_coordinator.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/network/submission_key.dart';
import 'package:masjid_core/storage/token_store.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../support/harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    useFakeSession();
    await UserSession.clear();
  });

  test('every request carries the version, platform and token', () async {
    PackageInfo.setMockInitialValues(
      appName: 'a',
      packageName: 'p',
      version: '1.6.0',
      buildNumber: '5',
      buildSignature: '',
    );
    await AppInfo.init();
    await signIn();
    final net = fakeApi((_) async => FakeServer.json(200, {'data': []}));
    await net.api.get('/x');

    final headers = net.server.requests.single.headers;
    expect(headers['X-App-Version'], '1.6.0+5');
    expect(headers['X-Platform'], 'android');
    expect(headers['Accept'], 'application/json');
    expect(headers['Authorization'], 'Bearer tok');
    expect(headers.containsKey('Idempotency-Key'), isFalse);
  });

  test('401 ends the session', () async {
    await signIn();
    final net = fakeApi((_) async => FakeServer.error(401, 'انتهت الجلسة'));
    final event = net.events.stream.first;

    await expectLater(net.api.get('/x'), throwsA(isA<SessionExpiredFailure>()));
    expect(await event, isA<SessionExpired>());
    expect(UserSession.token, isNull);
    expect(await getIt<TokenStore>().read(), isNull);
    expect(UserSession.isSignedIn, isFalse);
  });

  test('403 keeps the session', () async {
    await signIn();
    final net = fakeApi(
      (_) async => FakeServer.error(403, 'ممنوع', code: 'forbidden'),
    );
    final event = net.events.stream.first;

    await expectLater(net.api.get('/x'), throwsA(isA<ForbiddenFailure>()));
    expect(await event, isA<AccessDenied>());
    expect(UserSession.token, 'tok');
  });

  test(
    'a late 401 of the previous user does not sign out the new one',
    () async {
      await signIn();
      final net = fakeApi((_) async {
        await UserSession.start(
          token: 'other',
          userId: 9,
          name: 'ب',
          access: teacherAccess,
        );
        return FakeServer.error(401, 'انتهت الجلسة');
      });
      await expectLater(
        net.api.get('/x'),
        throwsA(isA<SessionExpiredFailure>()),
      );
      expect(UserSession.token, 'other');
    },
  );

  test('a save still running on the server is asked for again', () async {
    await signIn();
    var calls = 0;
    final net = fakeApi((_) async {
      calls++;
      return calls < 3
          ? FakeServer.error(409, 'قيد التنفيذ', code: 'request_in_progress')
          : FakeServer.json(201, {'data': 'done'});
    });
    final answer = await net.api.post('/x', data: {}, idempotencyKey: 'k1');
    expect(answer['data'], 'done');
    expect(net.server.requests.map((r) => r.headers['Idempotency-Key']), [
      'k1',
      'k1',
      'k1',
    ]);
  });

  test('other conflicts are not repeated, and waiting has an end', () async {
    await signIn();
    final exists = fakeApi(
      (_) async =>
          FakeServer.error(409, 'م', code: 'attendance_session_exists'),
    );
    await expectLater(
      exists.api.post('/x', idempotencyKey: 'k'),
      throwsA(isA<ConflictFailure>()),
    );
    expect(exists.server.requests, hasLength(1));

    final stuck = fakeApi(
      (_) async => FakeServer.error(409, 'م', code: 'request_in_progress'),
    );
    await expectLater(
      stuck.api.post('/x', idempotencyKey: 'k'),
      throwsA(isA<ConflictFailure>()),
    );
    expect(stuck.server.requests, hasLength(4));
  });

  test('a submission key lives as long as its input', () {
    var n = 0;
    final key = SubmissionKey(generate: () => 'k${++n}');
    expect(key.keyFor({'page': 1}), 'k1');
    expect(key.keyFor({'page': 1}), 'k1');
    expect(key.keyFor({'page': 2}), 'k2');
    key.clear();
    expect(key.keyFor({'page': 2}), 'k3');
    key.onFailure(const TimeoutFailure());
    expect(key.keyFor({'page': 2}), 'k3');
    key.onFailure(
      const ConflictFailure('م', errorCode: 'idempotency_key_reused'),
    );
    expect(key.keyFor({'page': 2}), 'k4');
  });

  group('SessionCoordinator', () {
    late List<String> visited;
    late List<String> messages;
    late String route;

    Future<void> run(
      SessionEvent event,
      Future<ResponseBody> Function(RequestOptions) answer, {
      int times = 1,
    }) async {
      visited = [];
      messages = [];
      final net = fakeApi(answer);
      final coordinator = SessionCoordinator(
        events: net.events,
        authService: AuthServiceImpl(apiConsumer: net.api),
        currentRoute: () => route,
        go: (location, {extra}) =>
            visited.add(extra == null ? location : '$location|$extra'),
        showMessage: messages.add,
      )..start();
      for (var i = 0; i < times; i++) {
        net.events.add(event);
      }
      await pumpEventQueue();
      coordinator.stop();
      expect(
        net.server.requests.where((r) => r.path == EndPoint.me).length,
        lessThanOrEqualTo(1),
      );
    }

    Map<String, dynamic> me(String name) {
      final json = fixture(name);
      (json['data'] as Map).remove('token');
      return json;
    }

    test('expired: tells the user and opens login', () async {
      await run(SessionExpired(), (_) async => FakeServer.json(200, {}));
      expect(visited, [Routes.login]);
      expect(messages, hasLength(1));
    });

    test('denied: refreshes once and leaves a lost screen', () async {
      await signIn();
      route = Routes.circleDetails;
      await run(
        AccessDenied(const ForbiddenFailure()),
        (_) async => FakeServer.json(200, me('login_examiner')),
        times: 3,
      );
      expect(visited, [Routes.examinerHome]);
      expect(UserSession.hasFeature('mobile_examiner'), isTrue);
    });

    test('denied: stays when the screen is still allowed', () async {
      await signIn();
      route = Routes.circleDetails;
      await run(
        AccessDenied(const ForbiddenFailure()),
        (_) async => FakeServer.json(200, me('login_main_teacher')),
      );
      expect(visited, isEmpty);
      expect(UserSession.isSignedIn, isTrue);
    });

    test('denied while offline changes nothing', () async {
      await signIn();
      route = Routes.circleDetails;
      await run(
        AccessDenied(const ForbiddenFailure()),
        (r) async => throw DioException.connectionError(
          requestOptions: r,
          reason: 'offline',
        ),
      );
      expect(visited, isEmpty);
      expect(UserSession.access, teacherAccess);
    });

    test('an account not allowed in the app sees why', () async {
      await signIn();
      route = Routes.myCircles;
      await run(
        AccessDenied(const ForbiddenFailure()),
        (_) async =>
            FakeServer.error(403, 'حسابك للوحة', code: 'mobile_access_denied'),
      );
      expect(visited, ['${Routes.noAccess}|حسابك للوحة']);
      expect(UserSession.access, AccessContext.none);
      expect(UserSession.isSignedIn, isTrue);
    });
  });
}
