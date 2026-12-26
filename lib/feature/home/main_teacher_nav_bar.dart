import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

enum HomeArea {
  circles(Icons.groups_outlined, Icons.groups, 'الحلقات', Routes.myCircles),
  recitation(
    Icons.menu_book_outlined,
    Icons.menu_book,
    'التسميع',
    Routes.generalRecitationMain,
  ),
  exams(Icons.quiz_outlined, Icons.quiz, 'الاختبارات', Routes.examinerHome);

  const HomeArea(this.icon, this.openIcon, this.label, this.route);
  final IconData icon;
  final IconData openIcon;
  final String label;
  final String route;
}

/// The parts of the app this user has, at the bottom of the main screens.
class MainTeacherNavBar extends StatelessWidget {
  const MainTeacherNavBar({super.key, required this.current});

  final HomeArea current;

  @override
  Widget build(BuildContext context) => AccessBuilder(
    builder: (context, access) {
      final areas = [
        if (RouteAccess.hasCirclesArea(access)) HomeArea.circles,
        if (RouteAccess.hasRecitationArea(access)) HomeArea.recitation,
        if (RouteAccess.hasExaminerArea(access)) HomeArea.exams,
      ];
      // One destination is no choice.
      if (areas.length < 2 || !areas.contains(current)) {
        return const SizedBox.shrink();
      }
      return NavigationBar(
        selectedIndex: areas.indexOf(current),
        onDestinationSelected: (index) {
          if (areas[index] != current) context.go(areas[index].route);
        },
        destinations: [
          for (final area in areas)
            NavigationDestination(
              icon: Icon(area.icon),
              selectedIcon: Icon(area.openIcon, color: context.colors.primary),
              label: area.label,
            ),
        ],
      );
    },
  );
}
