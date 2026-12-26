import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/account/data/guardian.dart';
import 'package:masjid_parents/feature/account/data/link_code.dart';
import 'package:masjid_parents/feature/account/presentation/account_checks.dart';
import 'package:masjid_parents/feature/account/presentation/submit_cubit.dart';
import 'package:masjid_parents/feature/account/widgets/account_form.dart';
import 'package:masjid_parents/feature/account/widgets/code_field.dart';
import 'package:masjid_parents/feature/account/widgets/relationship_field.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/routing/routes.dart';

/// One more child for an account that exists.
class LinkPage extends StatelessWidget {
  const LinkPage({super.key, this.code});

  /// From a card that opened the app.
  final String? code;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: _LinkForm(key: ValueKey(code), code: code),
  );
}

class _LinkForm extends StatefulWidget {
  const _LinkForm({super.key, required this.code});

  final String? code;

  @override
  State<_LinkForm> createState() => _LinkFormState();
}

class _LinkFormState extends State<_LinkForm> {
  late final _code = TextEditingController(text: widget.code);
  Relationship? _relationship;
  Map<String, String> _wrong = const {};

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(
      () => _wrong = AccountChecks.wrong({
        'code': AccountChecks.code(_code.text),
        'relationship': AccountChecks.relationship(_relationship),
      }),
    );
    if (_wrong.isNotEmpty) return;
    final cubit = context.read<SubmitCubit>();
    final children = await cubit.submit(
      () => getIt<AccountRepository>().link(
        code: LinkCode.parse(_code.text)!,
        relationship: _relationship!,
      ),
    );
    if (children != null) {
      getIt<ChildrenCubit>().replace(children);
      if (!mounted) return;
      AppToast.success(context, 'أُضيف ابنك إلى حسابك');
      context.go(Routes.home);
    } else if (cubit.state.failure is TimeoutFailure) {
      // The child may be there already.
      unawaited(getIt<ChildrenCubit>().load());
    }
  }

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    final failure = context.watch<SubmitCubit>().state.failure;
    final errors = {...?failure?.fieldErrors, ..._wrong};
    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (left, _) {
        if (!left) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إضافة ابن'),
          leading: BackButton(onPressed: _leave),
        ),
        body: AccountForm(
          intro: 'امسح بطاقة الربط التي أعطتك إياها إدارة المسجد.',
          fields: const {'code', 'relationship'},
          button: 'إضافة',
          onSubmit: _submit,
          timeoutText:
              'لم يصل الرد، وربما أُضيف ابنك. تحقق من قائمة أبنائك أولًا.',
          inputs: (_) => [
            CodeField(controller: _code, error: errors['code']),
            RelationshipField(
              value: _relationship,
              error: errors['relationship'],
              onChanged: (value) => setState(() => _relationship = value),
            ),
          ],
        ),
      ),
    );
  }
}
