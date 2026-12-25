import 'package:flutter/material.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/attendance_sessions_tab.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/students_tab.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_recitations_tab.dart';

enum CircleTab {
  sessions('جلسات الحضور'),
  students('الطلاب'),
  recitations('تسميع');

  const CircleTab(this.label);
  final String label;

  static List<CircleTab> visibleFor(AccessContext access) => [
    if (access.can('can_view_attendance') || access.can('can_take_attendance'))
      sessions,
    students,
    if (access.can('can_view_recitations')) recitations,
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
            color: AppColor.surfaceContainerLowest,
            child: TabBar(
              controller: tabController,
              labelColor: AppColor.primary,
              unselectedLabelColor: AppColor.outline,
              indicatorColor: AppColor.primaryContainer,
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
                    CircleTab.sessions => AttendanceSessionsTab(
                      circleId: circleId,
                    ),
                    CircleTab.students => StudentsTab(circleId: circleId),
                    CircleTab.recitations => CircleRecitationsTab(
                      circleId: circleId,
                      circleName: circleName,
                    ),
                  },
              ],
            ),
          ),
        ],
      ),
    );
  }
}
