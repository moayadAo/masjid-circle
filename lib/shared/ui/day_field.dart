import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/app_group.dart';

/// The day something happened, today at the latest. A row of an AppGroup.
class DayField extends StatelessWidget {
  const DayField({
    super.key,
    required this.label,
    required this.date,
    required this.onChanged,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final today = DateUtils.dateOnly(getIt<SyncEngine>().now().toLocal());
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isAfter(today) ? today : date,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null && context.mounted) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => _pick(context),
    child: AppRow(
      title: label,
      leading: Icon(
        Icons.calendar_today_rounded,
        size: AppIconSize.sm,
        color: context.colors.mutedForeground,
      ),
      trailing: Text(
        shownDay(isoDate(date)),
        style: AppTextStyle.labelLg(context, context.colors.primary, 15),
      ),
    ),
  );
}
