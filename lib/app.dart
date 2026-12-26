import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:masjid/core/widgets/app_scope.dart';
import 'package:masjid/feature/auth/session/session_guard.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/shared/app_providers/app_providers.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';
import 'package:masjid_core/env/env_badge.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilBootstrap.init(
      builder: (_, _) {
        return MultiBlocProvider(
          providers: appProviders,
          child: SessionGuard(
            child: MaterialApp.router(
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('ar'), Locale('en')],
              locale: const Locale('ar'),
              debugShowCheckedModeBanner: false,
              routerConfig: AppRouter.router,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              builder: (_, child) => AppScope(child: EnvBadge(child: child!)),
            ),
          ),
        );
      },
    );
  }
}
