import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/app_scope.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';
import 'package:masjid_core/network/api/dio_consumer.dart';
import 'package:masjid_core/network/session_events.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';
import 'package:masjid_test/fake_server.dart';
import 'package:masjid_test/fake_storage.dart';

export 'package:masjid_test/fake_server.dart';
export 'package:masjid_test/fake_storage.dart';
export 'package:masjid_test/settle.dart';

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
      session: const UserApiSession(),
      onFailure: diagnostics?.onFailure,
      quietPaths: const {EndPoint.me},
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
        home: AppScope(child: Scaffold(body: child)),
      ),
    ),
  );
  await tester.pump();
}
