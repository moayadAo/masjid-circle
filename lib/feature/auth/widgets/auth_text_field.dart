import 'package:masjid_core/constant/export_theme_files.dart';

/// A field of the login, with its name always in sight.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    this.autofill,
    this.suffix,
    this.obscureText = false,
    this.onDone,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?) validator;
  final String? autofill;
  final Widget? suffix;
  final bool obscureText;

  /// Given to the last field: the keyboard then sends the form.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: AppTextStyle.labelLg(context, null, 15)),
      const SizedBox(height: AppSpacing.sm),
      Semantics(
        label: label,
        child: TextFormField(
          controller: controller,
          obscureText: obscureText,
          autocorrect: false,
          enableSuggestions: false,
          textAlign: TextAlign.right,
          textDirection: TextDirection.ltr,
          autofillHints: [?autofill],
          textInputAction: onDone == null
              ? TextInputAction.next
              : TextInputAction.done,
          onFieldSubmitted: onDone == null ? null : (_) => onDone!(),
          validator: validator,
          style: AppTextStyle.bodyMd(context),
          decoration: InputDecoration(suffixIcon: suffix),
        ),
      ),
    ],
  );
}
