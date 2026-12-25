import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeInOut,
          ),
        );

    _animationController.forward();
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
    setState(() => _errorMessage = failure.message);
  }

  Future<void> _retryCheck() async {
    setState(() {
      _errorMessage = null;
    });
    await _checkSession();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: _handleAuthState,
      builder: (context, state) {
        final hasError = _errorMessage != null && _errorMessage!.isNotEmpty;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFF003527),
            body: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF003527),
                        const Color(0xFF003527).withValues(alpha: 0.95),
                      ],
                    ),
                  ),
                ),
                if (hasError) _buildErrorState() else _buildLoadingState(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(height: 40),
          FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                children: [
                  Container(
                    width: 120.w,
                    height: 120.w,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28.r),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFA6F2D1,
                          ).withValues(alpha: 0.15),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28.r),
                      child: SvgPicture.asset(
                        'assets/logo/logo_Transparent.svg',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  SizedBox(height: 32.h),
                  Text(
                    'أثر',
                    style: TextStyle(
                      fontSize: 48.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFA6F2D1),
                      fontFamily: 'NotoSansArabic',
                      letterSpacing: 1.5.w,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    'جارٍ التحقق من الجلسة...',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFFA6F2D1).withValues(alpha: 0.8),
                      fontFamily: 'NotoSansArabic',
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 24.h),
                  _buildLoadingBar(),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 32.h),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFA6F2D1).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: const Color(0xFFA6F2D1).withValues(alpha: 0.3),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: const Color(0xFFA6F2D1),
                        size: 18.sp,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'نظام إدارة الحلقات',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFA6F2D1),
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'الإصدار 1.4.1',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFFA6F2D1).withValues(alpha: 0.6),
                    fontFamily: 'NotoSansArabic',
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Container(
          padding: EdgeInsets.all(24.w),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(28.r),
            border: Border.all(
              color: const Color(0xFFA6F2D1).withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFA6F2D1).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.wifi_off_rounded,
                  color: const Color(0xFFA6F2D1),
                  size: 36.sp,
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                'تعذر الاتصال بالخادم',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                _errorMessage ??
                    'يرجى التحقق من الاتصال بالإنترنت ثم المحاولة مرة أخرى.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: const Color(0xFFA6F2D1).withValues(alpha: 0.9),
                  fontFamily: 'NotoSansArabic',
                  height: 1.7,
                ),
              ),
              SizedBox(height: 24.h),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _retryCheck,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFA6F2D1),
                    foregroundColor: const Color(0xFF003527),
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(
                    'إعادة المحاولة',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              // TextButton(
              //   onPressed: () => context.go(Routes.login),
              //   child: Text(
              //     'العودة لتسجيل الدخول',
              //     style: TextStyle(
              //       color: const Color(0xFFA6F2D1),
              //       fontFamily: 'NotoSansArabic',
              //       fontWeight: FontWeight.w600,
              //     ),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingBar() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Column(
          children: [
            SizedBox(
              width: 140.w,
              height: 2.h,
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFA6F2D1).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(1.r),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Transform.translate(
                      offset: Offset(
                        (_animationController.value * 280.w) - 140.w,
                        0,
                      ),
                      child: Container(
                        width: 70.w,
                        height: 2.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFA6F2D1),
                          borderRadius: BorderRadius.circular(1.r),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFA6F2D1,
                              ).withValues(alpha: 0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
