import 'package:flutter/services.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';

/// A titled input with the message about it.
class ExamField extends StatelessWidget {
  const ExamField({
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

/// One of the thirty juz.
class JuzDropdown extends StatelessWidget {
  const JuzDropdown({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    initialValue: value,
    isExpanded: true,
    hint: const Text('اختر الجزء'),
    items: [
      for (var juz = 1; juz <= 30; juz++)
        DropdownMenuItem(value: juz, child: Text('الجزء $juz')),
    ],
    onChanged: (juz) {
      if (juz != null) onChanged(juz);
    },
  );
}

class RatingChoice extends StatelessWidget {
  const RatingChoice({super.key, required this.value, required this.onChanged});

  final ExamRating? value;
  final ValueChanged<ExamRating> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xs,
    children: [
      for (final rating in ExamRating.values)
        ChoiceChip(
          label: Text(rating.label),
          selected: value == rating,
          onSelected: (_) => onChanged(rating),
        ),
    ],
  );
}

class ExamTextField extends StatelessWidget {
  const ExamTextField({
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

class ExamDateField extends StatelessWidget {
  const ExamDateField({
    super.key,
    required this.value,
    required this.today,
    required this.onChanged,
  });

  final DateTime value;
  final DateTime today;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: value.isAfter(today) ? today : value,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => _pick(context),
    icon: const Icon(Icons.calendar_today_rounded, size: AppIconSize.sm),
    label: Text(isoDate(value)),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      alignment: AlignmentDirectional.centerStart,
    ),
  );
}
