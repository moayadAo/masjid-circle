import 'package:flutter/material.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

class MainTeacherNavBar extends StatelessWidget {
  final int currentIndex;

  const MainTeacherNavBar({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return AccessBuilder(
      builder: (context, access) {
        final items = [
          if (RouteAccess.hasCirclesArea(access))
            _NavItem(
              icon: Icons.groups_outlined,
              activeIcon: Icons.groups,
              label: 'الحلقات',
              isActive: currentIndex == 0,
              onTap: () => _open(context, 0, Routes.myCircles),
            ),
          if (RouteAccess.hasRecitationArea(access))
            _NavItem(
              icon: Icons.menu_book_outlined,
              activeIcon: Icons.menu_book,
              label: 'التسميع',
              isActive: currentIndex == 1,
              onTap: () => _open(context, 1, Routes.generalRecitationMain),
            ),
          if (RouteAccess.hasExaminerArea(access))
            _NavItem(
              icon: Icons.quiz_outlined,
              activeIcon: Icons.quiz,
              label: 'الاختبارات',
              isActive: false,
              onTap: () => _open(context, 2, Routes.examinerHome),
            ),
        ];
        // One destination is no choice.
        if (items.length < 2) return const SizedBox.shrink();
        return _bar(items);
      },
    );
  }

  void _open(BuildContext context, int index, String route) {
    if (currentIndex != index) context.go(route);
  }

  Widget _bar(List<Widget> items) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: AppColor.surfaceContainerLowest,
          boxShadow: [
            BoxShadow(
              color: AppColor.primary.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: items,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColor.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColor.primary : AppColor.outline,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyle.labelLg(
                context,
                isActive ? AppColor.primary : AppColor.outline,
                null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
