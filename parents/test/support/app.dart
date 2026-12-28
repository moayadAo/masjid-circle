import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_parents/app.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/guardian.dart';
import 'package:masjid_test/fake_push.dart';
import 'package:masjid_test/fake_server.dart';
import 'package:masjid_test/fake_storage.dart';
import 'package:masjid_test/settle.dart';

export 'package:masjid_test/fake_push.dart';
export 'package:masjid_test/fake_server.dart';
export 'package:masjid_test/fake_storage.dart';
export 'package:masjid_test/settle.dart';

typedef Answer = Future<ResponseBody> Function(RequestOptions request);

/// The day after the recorded answers.
final today = DateTime(2026, 12, 25, 9);

/// A parent's phone: what it keeps, and the server it talks to.
class ParentPhone {
  ParentPhone({Answer? answer}) : server = FakeServer(answer ?? recorded) {
    registerApp(
      settings: settings,
      vault: vault,
      deviceId: 'phone-1',
      now: () => today,
      push: push,
      openPage: (page) async {
        opened.add(page);
        return true;
      },
      dio: Dio()..httpClientAdapter = server,
    );
    addTearDown(getIt.reset);
  }

  final FakeServer server;
  final push = FakePush();

  /// Pages opened in the browser.
  final opened = <Uri>[];
  final settings = FakeHive();
  final vault = FakeTokens();

  GuardianSession get session => getIt();
  List<String> get paths => [for (final r in server.requests) r.path];

  Future<void> signIn({int id = 1}) => session.start(
    token: 'tok',
    guardian: Guardian(
      id: id,
      name: 'أبو أنس',
      phone: '0991234567',
      mosque: 'مسجد الزهراء',
    ),
  );
}

/// What the server says when all is well.
Future<ResponseBody> recorded(RequestOptions request) async {
  const byEnd = {
    '/auth/register': 'registered',
    '/auth/login': 'logged_in',
    '/auth/link': 'linked',
    '/auth/logout': 'logged_out',
    '/auth/me': 'me',
    '/children': 'children',
    '/summary': 'summary',
    '/attendance': 'attendance',
    '/recitations': 'recitations',
    '/juz-exams': 'exams',
    '/points': 'points',
    '/feed': 'feed',
    '/read': 'event_read',
    '/read-all': 'events_read',
    '/devices': 'device_added',
    '/notification-preferences': 'preferences',
    '/delete-account': 'account_deleted',
  };
  if (request.path.contains('/devices/')) return ok('device_removed');
  if (request.method == 'PUT') return ok('preferences_saved');
  for (final MapEntry(key: end, value: name) in byEnd.entries) {
    if (request.path.endsWith(end)) return ok(name);
  }
  throw StateError('No recorded answer for ${request.path}');
}

ResponseBody ok(String name) => FakeServer.json(200, fixture(name));
ResponseBody refused(int status, String name) =>
    FakeServer.json(status, fixture(name));

/// [recorded], except for requests whose address ends with [end].
Answer except(String end, Answer answer) =>
    (request) =>
        request.path.endsWith(end) ? answer(request) : recorded(request);

Future<ResponseBody> offline(RequestOptions request) =>
    throw DioException.connectionError(requestOptions: request, reason: 'off');

/// The whole app on a phone of [size].
Future<void> openApp(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double textScale = 1,
  bool dark = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = dark
      ? Brightness.dark
      : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(const App());
  await settle(tester);
}

/// Lets toasts and timers end before the test does.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

Future<void> press(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

/// The input under [label].
Future<void> type(WidgetTester tester, String label, String text) async {
  final field = find.descendant(
    of: find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == 'AccountField',
      ),
    ),
    matching: find.byType(TextField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<ResponseBody> timeout(RequestOptions request) =>
    throw DioException.receiveTimeout(
      timeout: const Duration(seconds: 30),
      requestOptions: request,
    );
