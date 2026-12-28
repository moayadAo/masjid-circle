import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';

/// The same in the light and the dark look, like the logo on it.
final _ground = AppColors.light.primaryStrong;
final _mint = AppColors.light.primarySurface;

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkSession();
      }
    });
  }

  Future<void> _checkSession() async {
    if (!mounted) return;
    if (!UserSession.isSignedIn) {
      context.go(Routes.login);
      return;
    }
    await context.read<AuthCubit>().getMe();
  }

  void _handleAuthState(BuildContext context, AuthState state) {
    if (state is GetMeSuccessState) {
      context.go(RouteAccess.homeFor(UserSession.access));
      return;
    }

    if (state is! GetMeFailureState) return;
    final failure = state.failure;
    // The session coordinator takes the user to login.
    if (failure is SessionExpiredFailure) return;
    if (failure is ForbiddenFailure && failure.blocksApp) {
      context.go(Routes.noAccess, extra: failure.message);
      return;
    }
    // Without the server, the copy on this phone is what there is to work with.
    final home = RouteAccess.homeFor(UserSession.access);
    if (failure.isUnreachable && home != Routes.noAccess) {
      context.go(home);
      return;
    }
    setState(() => _errorMessage = failure.message);
  }

  Future<void> _retryCheck() async {
    setState(() {
      _errorMessage = null;
    });
    await _checkSession();
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthCubit, AuthState>(
    listener: _handleAuthState,
    child: Scaffold(
      backgroundColor: _ground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                SvgPicture.asset(
                  'assets/logo/logo_Transparent.svg',
                  width: 112,
                  height: 112,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'أثر',
                  style: AppTextStyle.figure(
                    context,
                  ).copyWith(color: _mint, fontSize: 44),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_errorMessage case final message? when message.isNotEmpty)
                  ..._failed(message)
                else
                  ..._waiting(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            'الإصدار ${AppInfo.version}',
            textAlign: TextAlign.center,
            style: AppTextStyle.caption(context).copyWith(color: _mint),
          ),
        ),
      ),
    ),
  );

  List<Widget> _waiting() => [
    SizedBox(
      width: 140,
      child: LinearProgressIndicator(
        minHeight: 3,
        color: _mint,
        backgroundColor: _mint.withValues(alpha: 0.2),
        semanticsLabel: 'جارٍ التحقق من الجلسة',
      ),
    ),
  ];

  List<Widget> _failed(String message) => [
    Text(
      message,
      textAlign: TextAlign.center,
      style: AppTextStyle.bodyMd(context).copyWith(color: _mint),
    ),
    const SizedBox(height: AppSpacing.lg),
    FilledButton.icon(
      onPressed: _retryCheck,
      style: FilledButton.styleFrom(
        backgroundColor: _mint,
        foregroundColor: _ground,
      ),
      icon: const Icon(Icons.refresh_rounded),
      label: const Text('إعادة المحاولة'),
    ),
  ];
}
