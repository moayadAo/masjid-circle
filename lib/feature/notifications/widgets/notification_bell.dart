import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

/// Opens the inbox, and says how much of it is unread.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) => AccessBuilder(
    builder: (context, access) => !RouteAccess.hasInbox(access)
        ? const SizedBox.shrink()
        : ValueListenableBuilder(
            valueListenable: getIt<NotificationsRepository>().unread,
            builder: (context, unread, _) => IconButton(
              tooltip: unread == 0
                  ? 'الإشعارات'
                  : 'الإشعارات، غير المقروءة: $unread',
              onPressed: () => context.push(Routes.notifications),
              icon: Badge(
                isLabelVisible: unread > 0,
                backgroundColor: context.colors.danger,
                textColor: context.colors.onDanger,
                label: Text(unread > 99 ? '99+' : '$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          ),
  );
}
