import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/feature/circle_reports/widgets/circle_reports_tab.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/attendance_sessions_tab.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/students_tab.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_recitations_tab.dart';
import 'package:masjid/feature/exams/widgets/circle_exams_tab.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/constant/export_theme_files.dart';

enum CircleTab {
  sessions('جلسات الحضور'),
  students('الطلاب'),
  recitations('تسميع'),
  exams('الاختبارات'),
  reports('التقارير');

  const CircleTab(this.label);
  final String label;

  static List<CircleTab> visibleFor(AccessContext access) => [
    if (access.can('can_view_attendance') || access.can('can_take_attendance'))
      sessions,
    students,
    if (access.can('can_view_recitations')) recitations,
    if (access.hasPermission('index juz exams')) exams,
    if (RouteAccess.hasReports(access)) reports,
  ];
}

class CircleDetailsTabs extends StatelessWidget {
  final TabController tabController;
  final List<CircleTab> tabs;
  final int circleId;
  final String circleName;

  const CircleDetailsTabs({
    super.key,
    required this.tabController,
    required this.tabs,
    required this.circleName,
    required this.circleId,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            color: context.colors.card,
            child: TabBar(
              controller: tabController,
              // More than three names do not fit beside each other on a small phone.
              isScrollable: tabs.length > 3,
              tabAlignment: tabs.length > 3 ? TabAlignment.start : null,
              labelColor: context.colors.primary,
              unselectedLabelColor: context.colors.mutedForeground,
              indicatorColor: context.colors.primary,
              indicatorWeight: 3,
              labelStyle: AppTextStyle.labelLg(context, null, null),
              tabs: [for (final tab in tabs) Tab(text: tab.label)],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: tabController,
              children: [
                for (final tab in tabs)
                  switch (tab) {
                    CircleTab.sessions => const AttendanceSessionsTab(),
                    CircleTab.students => StudentsTab(circleId: circleId),
                    CircleTab.recitations => CircleRecitationsTab(
                      circleId: circleId,
                      circleName: circleName,
                    ),
                    CircleTab.exams => CircleExamsTab(circleId: circleId),
                    CircleTab.reports => CircleReportsTab(circleId: circleId),
                  },
              ],
            ),
          ),
        ],
      ),
    );
  }
}
