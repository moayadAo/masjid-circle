import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';

/// The day of the recitation, today at the latest.
class RecitedDateField extends StatelessWidget {
  const RecitedDateField({
    super.key,
    required this.date,
    required this.onChanged,
  });

  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isAfter(today) ? today : date,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null && context.mounted) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pick(context),
      borderRadius: BorderRadius.circular(AppRadius.md.r),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md.w,
          vertical: AppSpacing.md.h,
        ),
        decoration: BoxDecoration(
          color: AppColor.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.md.r),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              color: AppColor.onSurfaceVariant,
            ),
            AppSpacing.sm.sbW,
            Expanded(
              child: Text(
                'تاريخ التسميع: ${ltr(isoDate(date))}',
                style: AppTextStyle.bodyLg(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
