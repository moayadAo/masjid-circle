import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/routing/app_router.dart';

/// Opens the sync centre, and says at a glance whether anything waits there.
class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, this.color = AppColor.primary});

  final Color color;

  static String _label(SyncStatus status) {
    if (status.needAttention > 0) return 'مركز المزامنة، عمليات تحتاج قرارك';
    if (status.waiting > 0) {
      return 'مركز المزامنة، بانتظار الإرسال: ${status.waiting}';
    }
    return 'مركز المزامنة';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: getIt<SyncEngine>().status,
      builder: (context, status, _) {
        final attention = status.needAttention > 0;
        return IconButton(
          tooltip: _label(status),
          onPressed: () => context.push(Routes.syncCenter),
          icon: Badge(
            isLabelVisible: attention || status.waiting > 0,
            backgroundColor: attention
                ? AppColor.error
                : AppColor.tertiaryContainer,
            textColor: attention ? AppColor.onError : AppColor.onTertiary,
            label: Text('${status.waiting + status.needAttention}'),
            child: Icon(
              status.online ? Icons.sync_rounded : Icons.cloud_off_outlined,
              color: color,
            ),
          ),
        );
      },
    );
  }
}
