import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/feature/auth/widgets/auth_text_field.dart';
import 'package:masjid/feature/auth/widgets/login_button.dart';
import 'package:masjid_core/design_app/spacing_system/icon_sizes.dart';
import 'package:masjid_core/design_app/spacing_system/spacing.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';

class LoginFormWidget extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;

  const LoginFormWidget({
    super.key,
    required this.formKey,
    required this.usernameController,
    required this.passwordController,
  });

  @override
  State<LoginFormWidget> createState() => _LoginFormWidgetState();
}

class _LoginFormWidgetState extends State<LoginFormWidget> {
  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        children: [
          // Username
          AuthTextField(
            controller: widget.usernameController,
            hintText: 'اسم المستخدم',
            suffixIcon: Icons.person_outline,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'اسم المستخدم مطلوب' : null,
          ),
          const SizedBox(height: AppSpacing.md),

          // Password
          BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (_, state) => state is TogglePasswordVisibilityState,
            builder: (context, state) {
              final isVisible = context.read<AuthCubit>().isPasswordVisible;
              return AuthTextField(
                controller: widget.passwordController,
                hintText: 'كلمة المرور',
                // prefixIcon: Icons.lock_outline,
                obscureText: !isVisible,

                suffixWidget: GestureDetector(
                  onTap: () =>
                      context.read<AuthCubit>().togglePasswordVisibility(),
                  child: Icon(
                    isVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: context.colors.mutedForeground,
                    size: AppIconSize.md,
                  ),
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'كلمة المرور مطلوبة' : null,
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),

          const SizedBox(height: AppSpacing.lg),

          // Login button
          BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (_, state) =>
                state is LoginLoadingState ||
                state is LoginSuccessState ||
                state is LoginFailureState ||
                state is LoginReadyState,
            builder: (context, state) {
              final coolingDown =
                  state is LoginFailureState && state.coolingDown;
              return LoginButton(
                isLoading: state is LoginLoadingState,
                onPressed: coolingDown
                    ? null
                    : () {
                        if (widget.formKey.currentState?.validate() ?? false) {
                          context.read<AuthCubit>().login(
                            username: widget.usernameController.text.trim(),
                            password: widget.passwordController.text,
                          );
                        }
                      },
              );
            },
          ),
        ],
      ),
    );
  }
}
