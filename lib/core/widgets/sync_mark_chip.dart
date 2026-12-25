import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/sync/sync_status.dart';

/// Shows on a record that the server does not have it as it is here.
class SyncMarkChip extends StatelessWidget {
  const SyncMarkChip({super.key, required this.mark});

  final SyncMark mark;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = switch (mark) {
      SyncMark.synced => (null, '', AppColor.outline),
      SyncMark.waiting => (
        Icons.schedule_rounded,
        'بانتظار المزامنة',
        AppColor.onTertiaryContainer,
      ),
      SyncMark.refused => (
        Icons.error_outline_rounded,
        'لم يُحفظ على الخادم',
        AppColor.error,
      ),
      SyncMark.conflict => (
        Icons.compare_arrows_rounded,
        'يحتاج قرارك',
        AppColor.error,
      ),
    };
    if (icon == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: AppTextStyle.labelLg(context, color, 12)),
        ],
      ),
    );
  }
}
