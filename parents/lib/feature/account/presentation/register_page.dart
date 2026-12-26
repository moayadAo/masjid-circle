import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/account/data/guardian.dart';
import 'package:masjid_parents/feature/account/data/link_code.dart';
import 'package:masjid_parents/feature/account/presentation/account_checks.dart';
import 'package:masjid_parents/feature/account/presentation/submit_cubit.dart';
import 'package:masjid_parents/feature/account/widgets/account_field.dart';
import 'package:masjid_parents/feature/account/widgets/account_form.dart';
import 'package:masjid_parents/feature/account/widgets/code_field.dart';
import 'package:masjid_parents/feature/account/widgets/relationship_field.dart';
import 'package:masjid_parents/routing/routes.dart';
import 'package:masjid_parents/shared/latin_digits.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key, this.code});

  /// From a card that opened the app.
  final String? code;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    // Another card while the page is open starts the form again.
    child: _RegisterForm(key: ValueKey(code), code: code),
  );
}

class _RegisterForm extends StatefulWidget {
  const _RegisterForm({super.key, required this.code});

  final String? code;

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  late final _code = TextEditingController(text: widget.code);
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  Relationship? _relationship;
  Map<String, String> _wrong = const {};

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(
      () => _wrong = AccountChecks.wrong({
        'code': AccountChecks.code(_code.text),
        'relationship': AccountChecks.relationship(_relationship),
        'name': AccountChecks.name(_name.text),
        'phone': AccountChecks.phone(_phone.text),
        'password': AccountChecks.newPassword(_password.text),
      }),
    );
    if (_wrong.isNotEmpty) return;
    // The router leaves this page by itself once the session starts.
    final done = await context.read<SubmitCubit>().submit(
      () => getIt<AccountRepository>().register(
        code: LinkCode.parse(_code.text)!,
        name: _name.text.trim(),
        phone: latinDigits(_phone.text.trim()),
        password: _password.text,
        relationship: _relationship!,
      ),
    );
    if (done != null) TextInput.finishAutofillContext();
  }

  /// Takes the card along: signing in goes on with it.
  void _login() =>
      context.go(Routes.withCode(Routes.login, LinkCode.parse(_code.text)));

  @override
  Widget build(BuildContext context) {
    final failure = context.watch<SubmitCubit>().state.failure;
    final errors = {...?failure?.fieldErrors, ..._wrong};
    return Scaffold(
      appBar: const PageAppBar(title: 'إنشاء حساب'),
      body: AccountForm(
        intro: 'تحتاج إلى بطاقة ربط من إدارة المسجد. لكل ابن بطاقة.',
        fields: const {'code', 'relationship', 'name', 'phone', 'password'},
        button: 'إنشاء الحساب',
        onSubmit: _submit,
        timeoutText: 'لم يصل الرد، وربما أُنشئ حسابك. جرّب تسجيل الدخول أولًا.',
        footer: [
          const SizedBox(height: AppSpacing.md),
          AppButton.secondary(
            label: 'لدي حساب، تسجيل الدخول',
            onPressed: _login,
          ),
        ],
        inputs: (submit) => [
          CodeField(controller: _code, error: errors['code']),
          RelationshipField(
            value: _relationship,
            error: errors['relationship'],
            onChanged: (value) => setState(() => _relationship = value),
          ),
          AccountField(
            label: 'اسمك',
            controller: _name,
            error: errors['name'],
            autofill: AutofillHints.name,
          ),
          AccountField(
            label: 'رقم الهاتف',
            controller: _phone,
            error: errors['phone'],
            keyboard: TextInputType.phone,
            autofill: AutofillHints.telephoneNumber,
            isLatin: true,
          ),
          AccountField(
            label: 'كلمة مرور جديدة',
            controller: _password,
            error: errors['password'],
            autofill: AutofillHints.newPassword,
            isSecret: true,
            isLatin: true,
            onDone: submit,
          ),
        ],
      ),
    );
  }
}
