import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';

/// Narrows a list to the days between two dates.
class DateRangeSheet extends StatefulWidget {
  final String? initialFromDate;
  final String? initialToDate;
  final void Function(String? fromDate, String? toDate) onApply;
  final VoidCallback onClear;

  const DateRangeSheet({
    super.key,
    required this.initialFromDate,
    required this.initialToDate,
    required this.onApply,
    required this.onClear,
  });

  @override
  State<DateRangeSheet> createState() => _DateRangeSheetState();
}

class _DateRangeSheetState extends State<DateRangeSheet> {
  late String? _from = widget.initialFromDate;
  late String? _to = widget.initialToDate;

  void _handleApply() {
    widget.onApply(_from, _to);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 24.h),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تصفية حسب التاريخ', style: AppTextStyle.headlineMd(context)),
            SizedBox(height: 16.h),
            DateRangeFields(
              from: _from,
              to: _to,
              onChanged: (from, to) => setState(() {
                _from = from;
                _to = to;
              }),
            ),
            SizedBox(height: 20.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      side: BorderSide(
                        color: context.colors.mutedForeground,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    onPressed: () {
                      widget.onClear();
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      'مسح',
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.primary,
                        14,
                      ).copyWith(color: context.colors.primary),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      backgroundColor: context.colors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    onPressed: _handleApply,
                    child: Text(
                      'تصفية',
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.onPrimary,
                        14,
                      ).copyWith(color: context.colors.onPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Two dates, `yyyy-MM-dd`, that are never in the wrong order or the future.
class DateRangeFields extends StatelessWidget {
  const DateRangeFields({
    super.key,
    required this.from,
    required this.to,
    required this.onChanged,
  });

  final String? from;
  final String? to;
  final void Function(String? from, String? to) onChanged;

  Future<void> _pick(BuildContext context, {required bool isFrom}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime parse(String? day, DateTime otherwise) =>
        DateTime.tryParse(day ?? '') ?? otherwise;
    final first = isFrom ? DateTime(2020) : parse(from, DateTime(2020));
    final last = isFrom ? parse(to, today) : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? parse(from, last) : parse(to, today),
      firstDate: first,
      lastDate: last,
      locale: const Locale('ar'),
    );
    if (picked == null) return;
    final day = isoDate(picked);
    isFrom ? onChanged(day, to) : onChanged(from, day);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _DateField(
        label: 'من تاريخ',
        value: from,
        onTap: () => _pick(context, isFrom: true),
      ),
      const SizedBox(height: AppSpacing.sm),
      _DateField(
        label: 'إلى تاريخ',
        value: to,
        onTap: () => _pick(context, isFrom: false),
      ),
    ],
  );
}

class _DateField extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: context.colors.muted,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 18.sp,
              color: context.colors.mutedForeground,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                value ?? label,
                style: AppTextStyle.bodyMd(context).copyWith(
                  color: value != null
                      ? context.colors.foreground
                      : context.colors.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
