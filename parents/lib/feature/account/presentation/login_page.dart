import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/account/presentation/account_checks.dart';
import 'package:masjid_parents/feature/account/presentation/submit_cubit.dart';
import 'package:masjid_parents/feature/account/widgets/account_field.dart';
import 'package:masjid_parents/feature/account/widgets/account_form.dart';
import 'package:masjid_parents/routing/routes.dart';
import 'package:masjid_parents/shared/latin_digits.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.code});

  /// Of a card that is waiting until its owner is signed in.
  final String? code;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: _LoginForm(code: code),
  );
}

class _LoginForm extends StatefulWidget {
  const _LoginForm({required this.code});

  final String? code;

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  Map<String, String> _wrong = const {};

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(
      () => _wrong = AccountChecks.wrong({
        'phone': AccountChecks.phone(_phone.text),
        'password': _password.text.isEmpty ? 'اكتب كلمة المرور.' : null,
      }),
    );
    if (_wrong.isNotEmpty) return;
    // The router leaves this page by itself once the session starts.
    final done = await context.read<SubmitCubit>().submit(
      () => getIt<AccountRepository>().login(
        phone: latinDigits(_phone.text.trim()),
        password: _password.text,
      ),
    );
    if (done != null) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) {
    final failure = context.watch<SubmitCubit>().state.failure;
    final errors = {...?failure?.fieldErrors, ..._wrong};
    return Scaffold(
      appBar: const PageAppBar(title: 'تسجيل الدخول'),
      body: AccountForm(
        heading: 'أثر الأهالي',
        intro: widget.code == null
            ? 'تابع حضور أبنائك وتسميعهم واختباراتهم في حلقات المسجد.'
            : 'سجّل الدخول، ثم نضيف ابنك من البطاقة.',
        fields: const {'phone', 'password'},
        button: 'تسجيل الدخول',
        onSubmit: _submit,
        timeoutText: 'الاتصال ضعيف ولم يصل الرد. أعد المحاولة.',
        footer: [
          const SizedBox(height: AppSpacing.md),
          AppButton.secondary(
            label: 'إنشاء حساب برمز الربط',
            onPressed: () =>
                context.go(Routes.withCode(Routes.register, widget.code)),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'نسيت كلمة المرور؟ راجع إدارة المسجد لتعطيك كلمة جديدة.',
            textAlign: TextAlign.center,
            style: AppTextStyle.bodyMd(
              context,
            ).copyWith(color: context.colors.mutedForeground),
          ),
        ],
        inputs: (submit) => [
          AccountField(
            label: 'رقم الهاتف',
            controller: _phone,
            error: errors['phone'],
            keyboard: TextInputType.phone,
            autofill: AutofillHints.telephoneNumber,
            isLatin: true,
          ),
          AccountField(
            label: 'كلمة المرور',
            controller: _password,
            error: errors['password'],
            autofill: AutofillHints.password,
            isSecret: true,
            isLatin: true,
            onDone: submit,
          ),
        ],
      ),
    );
  }
}
