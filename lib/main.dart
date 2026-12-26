import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:masjid/app.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/env/push_env.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/notifications/data/push/firebase_push.dart';
import 'package:masjid/feature/notifications/data/push/push_source.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/bloc_state/bloc_observer_app.dart';
import 'package:masjid_core/env/app_env.dart';

Future<void> main() async {
  final problem = AppEnv.problem;
  if (problem != null) throw StateError(problem);

  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Hive.initFlutter();
  initServiceLocator();
  Bloc.observer = const AppBlocObserver();
  await UserSession.init();
  await AppInfo.init();
  AppRouter.trackScreens(getIt<Diagnostics>());

  getIt.registerSingleton<PushSource>(
    await FirebasePush.connect(PushEnv.current),
  );

  runApp(
    DevicePreview(enabled: !kReleaseMode, builder: (context) => const App()),
  );
}
