import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/data/child.dart';
import 'package:masjid_parents/feature/children/data/child_records.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';
import 'package:masjid_parents/feature/children/presentation/child_tab.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/children/presentation/records_cubit.dart';
import 'package:masjid_parents/feature/children/widgets/records_tabs.dart';
import 'package:masjid_parents/feature/children/widgets/summary_tab.dart';

/// Everything the mosque recorded about one child. A tab asks the server when
/// it is opened for the first time.
class ChildPage extends StatelessWidget {
  const ChildPage({
    super.key,
    required this.childId,
    this.tab = ChildTab.summary,
  });

  final int childId;
  final ChildTab tab;

  static C _loading<C extends RecordsCubit<Object?>>(C cubit) {
    unawaited(cubit.load());
    return cubit;
  }

  @override
  Widget build(BuildContext context) {
    final ChildrenRepository repository = getIt();
    final ChildrenCubit children = getIt();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => _loading(
            RecordsCubit<Attendance>(
              (page) => repository.attendance(childId, page),
            ),
          ),
        ),
        BlocProvider(
          create: (_) => _loading(
            RecordsCubit<Recitation>(
              (page) => repository.recitations(childId, page),
            ),
          ),
        ),
        BlocProvider(
          create: (_) => _loading(
            RecordsCubit<Exam>((page) => repository.exams(childId, page)),
          ),
        ),
        BlocProvider(create: (_) => _loading(PointsCubit(repository, childId))),
      ],
      child: DefaultTabController(
        length: ChildTab.values.length,
        initialIndex: tab.index,
        child: Scaffold(
          appBar: AppBar(
            title: BlocBuilder<ChildrenCubit, RemoteState<List<Child>>>(
              bloc: children,
              builder: (_, _) => Text(
                children.nameOf(childId) ?? 'ملف الابن',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final tab in ChildTab.values) Tab(text: tab.label)],
            ),
          ),
          body: TabBarView(
            children: [
              for (final tab in ChildTab.values)
                switch (tab) {
                  ChildTab.summary => SummaryTab(childId: childId),
                  ChildTab.attendance => const AttendanceTab(),
                  ChildTab.recitations => const RecitationsTab(),
                  ChildTab.exams => const ExamsTab(),
                  ChildTab.points => const PointsTab(),
                },
            ],
          ),
        ),
      ),
    );
  }
}
