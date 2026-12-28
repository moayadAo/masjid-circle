import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/account/presentation/account_checks.dart';
import 'package:masjid_parents/feature/account/presentation/submit_cubit.dart';
import 'package:masjid_parents/feature/account/widgets/account_field.dart';
import 'package:masjid_parents/feature/account/widgets/account_form.dart';

/// Leaving for good. Both stores ask for it inside the app.
class DeleteAccountPage extends StatelessWidget {
  const DeleteAccountPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => SubmitCubit(), child: const _DeleteForm());
}

class _DeleteForm extends StatefulWidget {
  const _DeleteForm();

  @override
  State<_DeleteForm> createState() => _DeleteFormState();
}

class _DeleteFormState extends State<_DeleteForm> {
  static const _whatHappens = [
    (
      Icons.person_remove_outlined,
      'يُحذف اسمك ورقم هاتفك وكلمة مرورك، ولا يمكن استرجاعها.',
    ),
    (
      Icons.link_off_rounded,
      'تنقطع متابعتك لأبنائك. للعودة تحتاج إلى بطاقة ربط جديدة من المسجد.',
    ),
    (
      Icons.menu_book_outlined,
      'لا يتأثر أبناؤك: يبقى حضورهم وتسميعهم ونقاطهم في سجل المسجد.',
    ),
  ];

  final _password = TextEditingController();
  Map<String, String> _wrong = const {};

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(
      () => _wrong = AccountChecks.wrong({
        'password': _password.text.isEmpty ? 'اكتب كلمة المرور.' : null,
      }),
    );
    if (_wrong.isNotEmpty) return;
    // The router leaves this page by itself once the session is over.
    final overlay = Overlay.of(context, rootOverlay: true);
    final done = await context.read<SubmitCubit>().submit(
      () => getIt<AccountRepository>().delete(password: _password.text),
    );
    if (done != null && overlay.mounted) {
      AppToast.successOn(overlay, 'حُذف حسابك وبياناتك.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = context.watch<SubmitCubit>().state.failure;
    final errors = {...?failure?.fieldErrors, ..._wrong};
    return Scaffold(
      appBar: const PageAppBar(title: 'حذف الحساب'),
      body: AccountForm(
        intro: 'عند حذف حسابك:',
        fields: const {'password'},
        button: 'حذف حسابي نهائيًا',
        isDestructive: true,
        onSubmit: _submit,
        timeoutText:
            'لم يصل الرد، وربما حُذف حسابك. أعد المحاولة، فإن كان قد حُذف '
            'عدت إلى شاشة الدخول.',
        inputs: (submit) => [
          for (final (icon, text) in _whatHappens)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: context.colors.mutedForeground),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(text, style: AppTextStyle.bodyMd(context)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          AccountField(
            label: 'كلمة المرور، للتأكد أنك صاحب الحساب',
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
