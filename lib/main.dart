import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:masjid/app.dart';
import 'package:masjid/core/app_info/app_info.dart';
import 'package:masjid/core/bloc_state/bloc_observer_app.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Hive.initFlutter();
  await initServiceLocator();
  Bloc.observer = MyCubitObserver();
  await UserSession.init();
  await AppInfo.init();

  runApp(DevicePreview(enabled: !kReleaseMode, builder: (context) => App()));
}
