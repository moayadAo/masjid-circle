import 'package:flutter/services.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/form_errors.dart';

/// An input with its name above it and what is wrong with it below.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.error,
    required this.child,
  });

  final String label;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: FieldErrorSlot(
      error: error,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AppTextStyle.labelLg(context, null, 15)),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    ),
  );
}

/// A line or more of text, or a number typed in either kind of digits.
class PlainTextField extends StatelessWidget {
  const PlainTextField({
    super.key,
    required this.initial,
    required this.onChanged,
    required this.maxLength,
    this.hint,
    this.maxLines = 1,
    this.isNumber = false,
  });

  final String initial;
  final ValueChanged<String> onChanged;
  final int maxLength;
  final String? hint;
  final int maxLines;
  final bool isNumber;

  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: initial,
    onChanged: onChanged,
    maxLength: maxLength,
    maxLines: maxLines,
    keyboardType: isNumber
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    inputFormatters: [
      if (isNumber) FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩.,٫]')),
    ],
    style: AppTextStyle.bodyMd(context),
    decoration: InputDecoration(hintText: hint, counterText: ''),
  );
}
