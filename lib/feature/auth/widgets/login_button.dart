import 'package:flutter/material.dart';
import 'package:masjid/core/widgets/app_button.dart';

class LoginButton extends StatelessWidget {
  const LoginButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => AppButton(
    label: 'تسجيل الدخول',
    icon: Icons.login,
    loading: isLoading,
    onPressed: onPressed,
  );
}
