import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/bloc_state/bloc_observer_app.dart';
import 'package:masjid_core/env/app_env.dart';
import 'package:masjid_core/push/firebase_push.dart';
import 'package:masjid_core/push/push_env.dart';
import 'package:masjid_core/storage/hive_helper.dart';
import 'package:masjid_core/storage/token_store.dart';
import 'package:masjid_parents/app.dart';
import 'package:masjid_parents/core/device_id.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';

Future<void> main() async {
  final problem = AppEnv.problem;
  if (problem != null) throw StateError(problem);

  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Hive.initFlutter();
  await AppInfo.init();
  Bloc.observer = const AppBlocObserver();

  final settings = HiveHelper();
  registerApp(
    settings: settings,
    vault: const SecureTokenStore(),
    deviceId: await deviceId(settings),
    push: await FirebasePush.connect(PushEnv.current),
  );
  await getIt<GuardianSession>().init();

  runApp(const App());
}
