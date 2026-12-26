import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/sync/sync_engine.dart';

/// Says that the screen shows the copy on this phone, and how old it is.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final engine = getIt<SyncEngine>();
    return ValueListenableBuilder(
      valueListenable: engine.status,
      builder: (context, status, _) {
        final updated = status.updatedAt;
        return NoticeStrip(
          icon: Icons.cloud_off_outlined,
          text: updated == null
              ? 'أنت غير متصل بالإنترنت.'
              : 'أنت غير متصل. آخر تحديث: ${agoLabel(updated, engine.now())}.',
        );
      },
    );
  }
}

class NoticeStrip extends StatelessWidget {
  const NoticeStrip({
    super.key,
    required this.icon,
    required this.text,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.colors.warningSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: AppIconSize.sm,
              color: context.colors.accentStrong,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: AppTextStyle.bodyMd(
                  context,
                ).copyWith(color: context.colors.accentStrong, fontSize: 13),
              ),
            ),
            if (action != null)
              TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
