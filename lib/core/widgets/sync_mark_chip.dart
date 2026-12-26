import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// Shows on a record that the server does not have it as it is here.
class SyncMarkChip extends StatelessWidget {
  const SyncMarkChip({super.key, required this.mark});

  final SyncMark mark;

  @override
  Widget build(BuildContext context) {
    final (icon, label, color) = switch (mark) {
      SyncMark.synced => (null, '', context.colors.mutedForeground),
      SyncMark.waiting => (
        Icons.schedule_rounded,
        'بانتظار المزامنة',
        context.colors.accentStrong,
      ),
      SyncMark.refused => (
        Icons.error_outline_rounded,
        'لم يُحفظ على الخادم',
        context.colors.danger,
      ),
      SyncMark.conflict => (
        Icons.compare_arrows_rounded,
        'يحتاج قرارك',
        context.colors.danger,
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
