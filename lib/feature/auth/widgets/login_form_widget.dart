import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_cubit.dart';
import 'package:masjid/feature/auth/presentation/cubit/auth_state.dart';
import 'package:masjid/feature/auth/widgets/auth_text_field.dart';
import 'package:masjid/feature/auth/widgets/login_button.dart';
import 'package:masjid_core/design_app/spacing_system/spacing.dart';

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
  void _submit() {
    if (!(widget.formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().login(
      username: widget.usernameController.text.trim(),
      password: widget.passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: AutofillGroup(
        child: Column(
          children: [
            AuthTextField(
              controller: widget.usernameController,
              label: 'اسم المستخدم',
              autofill: AutofillHints.username,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'اسم المستخدم مطلوب' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            BlocBuilder<AuthCubit, AuthState>(
              buildWhen: (_, state) => state is TogglePasswordVisibilityState,
              builder: (context, state) {
                final cubit = context.read<AuthCubit>();
                final isVisible = cubit.isPasswordVisible;
                return AuthTextField(
                  controller: widget.passwordController,
                  label: 'كلمة المرور',
                  autofill: AutofillHints.password,
                  obscureText: !isVisible,
                  onDone: _submit,
                  suffix: IconButton(
                    tooltip: isVisible
                        ? 'إخفاء كلمة المرور'
                        : 'إظهار كلمة المرور',
                    onPressed: cubit.togglePasswordVisibility,
                    icon: Icon(
                      isVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'كلمة المرور مطلوبة' : null,
                );
              },
            ),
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
                  onPressed: coolingDown ? null : _submit,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
