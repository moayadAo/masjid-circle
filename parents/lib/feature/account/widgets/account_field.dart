import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/labeled_field.dart';

/// One line of an account form.
class AccountField extends StatefulWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.controller,
    required this.error,
    this.hint,
    this.keyboard,
    this.autofill,
    this.isSecret = false,
    this.isLatin = false,
    this.suffix,
    this.onDone,
  });

  final String label;
  final TextEditingController controller;
  final String? error;
  final String? hint;
  final TextInputType? keyboard;
  final String? autofill;

  /// Hidden until the eye is pressed.
  final bool isSecret;

  /// Written from left to right: numbers, codes and passwords.
  final bool isLatin;
  final Widget? suffix;

  /// Given to the last field: the keyboard then sends the form.
  final VoidCallback? onDone;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: widget.label,
    error: widget.error,
    child: TextField(
      controller: widget.controller,
      obscureText: widget.isSecret && !_shown,
      autocorrect: !widget.isLatin,
      enableSuggestions: !widget.isLatin,
      keyboardType: widget.keyboard,
      textDirection: widget.isLatin ? TextDirection.ltr : null,
      // On the right, like every other input.
      textAlign: widget.isLatin ? TextAlign.end : TextAlign.start,
      autofillHints: [?widget.autofill],
      textInputAction: widget.onDone == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: widget.onDone == null ? null : (_) => widget.onDone!(),
      style: AppTextStyle.bodyMd(context),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintTextDirection: widget.isLatin ? TextDirection.ltr : null,
        suffixIcon: widget.isSecret
            ? IconButton(
                tooltip: _shown ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
                onPressed: () => setState(() => _shown = !_shown),
                icon: Icon(
                  _shown
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : widget.suffix,
      ),
    ),
  );
}
