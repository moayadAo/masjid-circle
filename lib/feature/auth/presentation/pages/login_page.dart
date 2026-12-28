import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/feature/auth/widgets/login_form_widget.dart';
import 'package:masjid/feature/auth/widgets/login_header_widget.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/design_app/spacing_system/spacing.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleStateChanges(BuildContext context, AuthState state) {
    if (state is LoginSuccessState) {
      AppToast.success(context, 'تم تسجيل الدخول بنجاح');
      context.go(RouteAccess.homeFor(UserSession.access));
    } else if (state is LoginFailureState) {
      AppToast.error(context, state.failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: BlocListener<AuthCubit, AuthState>(
          listener: _handleStateChanges,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LoginHeaderWidget(),
                  const SizedBox(height: AppSpacing.xl),
                  LoginFormWidget(
                    formKey: _formKey,
                    usernameController: _usernameController,
                    passwordController: _passwordController,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
