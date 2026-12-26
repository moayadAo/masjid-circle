import 'package:masjid/core/constant/export_theme_files.dart';

/// How much the chosen range is, or why it cannot be saved.
class RangeSummary extends StatelessWidget {
  const RangeSummary({super.key, required this.text, required this.problem});

  /// Null when the range is wrong.
  final String? text;
  final String problem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Text(
        text ?? problem,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
        style: AppTextStyle.bodyMd(context).copyWith(
          color: text == null
              ? context.colors.danger
              : context.colors.mutedForeground,
        ),
      ),
    );
  }
}
