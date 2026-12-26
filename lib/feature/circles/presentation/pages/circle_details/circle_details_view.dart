import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_sessions_cubit.dart';
import 'package:masjid/feature/attendance/presentation/cubit/new_session_cubit.dart';
import 'package:masjid/feature/attendance/widgets/add_session_bottom_sheet.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_action_button.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_app_bar.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_body.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/routing/app_router.dart';

class CircleDetailsView extends StatefulWidget {
  final int circleId;
  final String circleName;
  final CircleTab? initialTab;

  const CircleDetailsView({
    super.key,
    required this.circleId,
    required this.circleName,
    this.initialTab,
  });

  @override
  State<CircleDetailsView> createState() => _CircleDetailsViewState();
}

class _CircleDetailsViewState extends State<CircleDetailsView>
    with SingleTickerProviderStateMixin {
  // Decided once per visit, so a permission change never moves the open tab.
  late final List<CircleTab> _tabs = CircleTab.visibleFor(UserSession.access);
  late final TabController _tabController = TabController(
    length: _tabs.length,
    initialIndex: math.max(0, _tabs.indexOf(widget.initialTab ?? _tabs.first)),
    vsync: this,
  )..addListener(() => setState(() {}));

  // Each list loads when its tab is first opened.
  late final _sessions = AttendanceSessionsCubit(
    repository: getIt(),
    circleId: widget.circleId,
  );

  CircleTab get _openTab => _tabs[_tabController.index];

  @override
  void dispose() {
    _tabController.dispose();
    _sessions.close();
    super.dispose();
  }

  Future<void> _addSession() async {
    final session = await showModalBottomSheet<AttendanceSessionModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider(
        create: (_) => NewSessionCubit(repository: getIt()),
        child: AddSessionBottomSheet(circleId: widget.circleId),
      ),
    );
    if (session == null || !mounted) return;
    await context.push(Routes.attendanceSessionPath(session.localId));
    if (mounted) await _sessions.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => _sessions..load()),
        BlocProvider(
          create: (_) => CircleStudentsCubit(
            repository: getIt(),
            circleId: widget.circleId,
          )..load(),
        ),
      ],
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: CircleDetailsAppBar(circleName: widget.circleName),
          body: CircleDetailsBody(
            tabController: _tabController,
            tabs: _tabs,
            circleId: widget.circleId,
            circleName: widget.circleName,
          ),
          floatingActionButton: AccessBuilder(
            builder: (context, access) => CircleDetailsActionButton(
              isVisible:
                  _openTab == CircleTab.sessions &&
                  access.can('can_take_attendance'),
              onPressed: _addSession,
            ),
          ),
        ),
      ),
    );
  }
}
