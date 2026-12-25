import 'package:masjid/core/constant/export_theme_files.dart';

/// The top of a screen that was opened from another one.
class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PageAppBar({super.key, required this.title});

  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: AppColor.surfaceContainerLowest,
    foregroundColor: AppColor.primary,
    elevation: 0,
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyle.headlineMd(
        context,
      ).copyWith(color: AppColor.primary, fontSize: 18),
    ),
  );
}
