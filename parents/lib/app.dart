import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';
import 'package:masjid_core/env/env_badge.dart';
import 'package:masjid_parents/app_guard.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/routing/app_router.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _router = buildRouter(getIt());

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScreenUtilBootstrap.init(
    builder: (_, _) => AppGuard(
      router: _router,
      child: MaterialApp.router(
        title: 'أثر الأهالي',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        routerConfig: _router,
        builder: (_, child) => EnvBadge(child: child!),
      ),
    ),
  );
}
