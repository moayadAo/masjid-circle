import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/qr_scanner_page.dart';
import 'package:masjid_parents/feature/account/data/link_code.dart';
import 'package:masjid_parents/feature/account/widgets/account_field.dart';

/// The code of the card, scanned or typed.
class CodeField extends StatelessWidget {
  const CodeField({super.key, required this.controller, required this.error});

  final TextEditingController controller;
  final String? error;

  Future<void> _scan(BuildContext context) async {
    final scanned = await scanCode(context, title: 'مسح بطاقة الربط');
    if (scanned == null || !context.mounted) return;
    final code = LinkCode.parse(scanned);
    if (code == null) {
      return AppToast.warning(
        context,
        'هذا الرمز ليس من بطاقة ربط وليّ الأمر.',
      );
    }
    controller.text = code;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppButton.secondary(
        label: 'مسح بطاقة الربط',
        icon: Icons.qr_code_scanner_rounded,
        onPressed: () => _scan(context),
      ),
      const SizedBox(height: AppSpacing.md),
      AccountField(
        label: 'أو اكتب الرمز',
        controller: controller,
        error: error,
        hint: 'ABCD-2345',
        isLatin: true,
      ),
    ],
  );
}
