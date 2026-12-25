import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/auth/widgets/logout_confirm_dialog.dart';
import 'package:masjid/feature/examiner/presentation/pages/mosque_students_page.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/exams_list_view.dart';
import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

enum _HomeTab {
  students('طلاب المسجد', Icons.group_rounded),
  exams('الاختبارات', Icons.quiz_rounded);

  const _HomeTab(this.title, this.icon);
  final String title;
  final IconData icon;
}

class ExaminerHomePage extends StatefulWidget {
  const ExaminerHomePage({super.key});

  @override
  State<ExaminerHomePage> createState() => _ExaminerHomePageState();
}

class _ExaminerHomePageState extends State<ExaminerHomePage> {
  final _exams = ExamsCubit(repository: getIt(), scope: const MosqueExams());
  var _tab = _HomeTab.students;

  @override
  void dispose() {
    _exams.close();
    super.dispose();
  }

  void _open(int index) {
    setState(() => _tab = _HomeTab.values[index]);
    // Exams recorded on a student's page are listed here too.
    if (_tab == _HomeTab.exams) {
      unawaited(_exams.state.items == null ? _exams.load() : _exams.refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: Text(_tab.title),
        actions: [
          const SyncBadge(color: AppColor.background),
          AccessBuilder(
            builder: (context, access) => RouteAccess.hasCirclesArea(access)
                ? IconButton(
                    icon: const Icon(
                      Icons.groups_rounded,
                      color: AppColor.background,
                    ),
                    tooltip: 'الحلقات',
                    onPressed: () => context.go(Routes.myCircles),
                  )
                : const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: AppColor.background),
            tooltip: 'تسجيل الخروج',
            onPressed: () => showLogoutConfirmDialog(context),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab.index,
        children: [
          const MosqueStudentsPage(),
          BlocProvider.value(value: _exams, child: const ExamsListView()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: _open,
        backgroundColor: AppColor.surface,
        indicatorColor: AppColor.primaryFixed.withValues(alpha: 0.4),
        destinations: [
          for (final tab in _HomeTab.values)
            NavigationDestination(icon: Icon(tab.icon), label: tab.title),
        ],
      ),
    );
  }
}
