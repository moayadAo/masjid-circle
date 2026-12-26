import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/auth/widgets/logout_confirm_dialog.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

enum _Item {
  report(Icons.bug_report_outlined, 'إبلاغ عن مشكلة'),
  myReports(Icons.history_rounded, 'بلاغاتي'),
  signOut(Icons.logout_rounded, 'تسجيل الخروج');

  const _Item(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// What is not needed in every lesson, at the top of the main screens.
class HomeMenu extends StatelessWidget {
  const HomeMenu({super.key, required this.color, this.canSignOut = true});

  final Color color;
  final bool canSignOut;

  void _open(BuildContext context, _Item item) {
    switch (item) {
      case _Item.report:
        context.push(Routes.newBugReport);
      case _Item.myReports:
        context.push(Routes.bugReports);
      case _Item.signOut:
        showLogoutConfirmDialog(context);
    }
  }

  @override
  Widget build(BuildContext context) => AccessBuilder(
    builder: (context, access) {
      final items = [
        if (RouteAccess.hasBugReports(access)) ...[
          _Item.report,
          _Item.myReports,
        ],
        if (canSignOut) _Item.signOut,
      ];
      if (items.isEmpty) return const SizedBox.shrink();
      return PopupMenuButton<_Item>(
        icon: Icon(Icons.more_vert, color: color),
        tooltip: 'المزيد',
        onSelected: (item) => _open(context, item),
        itemBuilder: (_) => [
          for (final item in items)
            PopupMenuItem(
              value: item,
              child: Row(
                children: [
                  Icon(item.icon, color: AppColor.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.md),
                  Flexible(child: Text(item.label)),
                ],
              ),
            ),
        ],
      );
    },
  );
}
