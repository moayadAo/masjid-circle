import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid/core/design_app/theme/app_theme.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/network/api/dio_consumer.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/storage/hive_helper.dart';
import 'package:masjid/core/storage/token_store.dart';
import 'package:masjid/core/user_session/user_session.dart';

/// Real server answers, copied from the API collection.
Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
        as Map<String, dynamic>;

/// Session storage kept in memory.
class FakeHive extends HiveHelper {
  final Map<String, Object?> values = {};

  @override
  Future<void> saveData<T>(String boxName, String key, T value) async =>
      values[key] = value;

  @override
  Future<T?> getData<T>(String boxName, String key) async => values[key] as T?;

  @override
  Future<void> deleteData(String boxName, String key) async =>
      values.remove(key);
}

class FakeTokens implements TokenStore {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> delete() async => token = null;
}

FakeHive useFakeSession() {
  final hive = FakeHive();
  if (getIt.isRegistered<TokenStore>()) getIt.unregister<TokenStore>();
  getIt.registerSingleton<TokenStore>(FakeTokens());
  if (getIt.isRegistered<HiveHelper>()) getIt.unregister<HiveHelper>();
  getIt.registerSingleton<HiveHelper>(hive);
  return hive;
}

const teacherAccess = AccessContext(
  abilities: {
    'can_take_attendance': true,
    'can_view_attendance': true,
    'can_create_recitation': true,
    'can_view_recitations': true,
  },
  features: {
    'mobile_my_circles': true,
    'mobile_attendance': true,
    'mobile_recitation': true,
    'mobile_student_profile': true,
  },
  circlesCount: 1,
  cycleId: 2,
  cycleName: 'دورة الشتاء',
);

const examinerAccess = AccessContext(
  abilities: {'can_create_juz_exam': true, 'can_create_recitation': true},
  features: {
    'mobile_my_circles': true,
    'mobile_recitation': true,
    'mobile_examiner': true,
  },
  cycleId: 2,
);

Future<void> signIn([AccessContext access = teacherAccess]) =>
    UserSession.start(token: 'tok', userId: 2, name: 'أحمد', access: access);

/// Answers requests from a function instead of the network.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.answer);

  Future<ResponseBody> Function(RequestOptions request) answer;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return answer(options);
  }

  @override
  void close({bool force = false}) {}

  static ResponseBody json(
    int status,
    Object? body, {
    Map<String, List<String>> headers = const {},
  }) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...headers,
    },
  );

  static ResponseBody error(
    int status,
    String message, {
    String? code,
    Object? data,
  }) => json(status, {
    'data': data,
    'status': false,
    'message': message,
    'code': status,
    'meta': [],
    'error_code': ?code,
  });
}

({DioConsumer api, FakeServer server, SessionEvents events}) fakeApi(
  Future<ResponseBody> Function(RequestOptions request) answer, {
  Diagnostics? diagnostics,
}) {
  final server = FakeServer(answer);
  final events = SessionEvents();
  final dio = Dio()..httpClientAdapter = server;
  return (
    api: DioConsumer(
      dio: dio,
      events: events,
      diagnostics: diagnostics,
      inProgressDelay: Duration.zero,
      logRequests: false,
    ),
    server: server,
    events: events,
  );
}

/// The app's surroundings for one widget, on a phone-sized screen.
Future<void> pumpScreen(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(440, 956);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilBootstrap.init(
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pump();
}

/// Lets requests finish and screens follow, without waiting for shimmers.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// Runs [action] in the same zone as the screens. Work a screen has started
/// never finishes inside `runAsync`, so waiting for it there would hang.
Future<T> during<T>(WidgetTester tester, Future<T> Function() action) async {
  late T result;
  var done = false;
  Object? error;
  unawaited(
    action().then(
      (value) {
        result = value;
        done = true;
      },
      onError: (Object e) {
        error = e;
        done = true;
      },
    ),
  );
  for (var i = 0; i < 20 && !done; i++) {
    await settle(tester);
  }
  if (error != null) throw error!;
  if (!done) fail('The action did not finish.');
  return result;
}
