import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/auth/widgets/logout_confirm_dialog.dart';
import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

class RecitationAppBar extends StatelessWidget implements PreferredSizeWidget {
  const RecitationAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    // For someone who only recites, this is the home screen.
    final isHome =
        RouteAccess.homeFor(UserSession.access) == Routes.generalRecitation;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AppBar(
        backgroundColor: AppColor.primary,
        foregroundColor: AppColor.onPrimary,
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Text(
          'تسميع',
          style: AppTextStyle.headlineMd(
            context,
          ).copyWith(color: AppColor.onPrimary),
        ),
        actions: [
          const SyncBadge(color: AppColor.onPrimary),
          if (isHome)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'تسجيل الخروج',
              onPressed: () => showLogoutConfirmDialog(context),
            ),
        ],
      ),
    );
  }
}
