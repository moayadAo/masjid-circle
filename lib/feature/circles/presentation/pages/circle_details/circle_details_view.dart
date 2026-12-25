import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/attendance/data_source/model/attendance_models.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_sessions_cubit.dart';
import 'package:masjid/feature/attendance/widgets/add_session_bottom_sheet.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_action_button.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_app_bar.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_body.dart';
import 'package:masjid/routing/app_router.dart';

class CircleDetailsView extends StatefulWidget {
  final int circleId;
  final String circleName;

  const CircleDetailsView({
    super.key,
    required this.circleId,
    required this.circleName,
  });

  @override
  State<CircleDetailsView> createState() => _CircleDetailsViewState();
}

class _CircleDetailsViewState extends State<CircleDetailsView>
    with SingleTickerProviderStateMixin {
  // Decided once per visit, so a permission change never moves the open tab.
  late final List<CircleTab> _tabs = CircleTab.visibleFor(UserSession.access);
  late final TabController _tabController;
  bool _hasLoadedStudents = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(_onTabChanged);

    if (_tabs.contains(CircleTab.sessions)) {
      context.read<AttendanceSessionsCubit>().loadSessions(
        circleId: widget.circleId,
      );
    }
    _loadStudentsIfOpen();
  }

  CircleTab get _openTab => _tabs[_tabController.index];

  void _loadStudentsIfOpen() {
    if (_openTab != CircleTab.students || _hasLoadedStudents) return;
    _hasLoadedStudents = true;
    context.read<CirclesCubit>().getCircleStudents(circleId: widget.circleId);
  }

  void _onTabChanged() {
    _loadStudentsIfOpen();

    setState(() {});
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showAddSessionSheet() async {
    final sessions = context.read<AttendanceSessionsCubit>();
    final session = await showModalBottomSheet<AttendanceSessionModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: sessions,
        child: AddSessionBottomSheet(circleId: widget.circleId),
      ),
    );

    if (session == null || !mounted) return;
    await context.push(
      Routes.attendanceSessionPath(session.id),
      extra: session,
    );

    if (!mounted) return;
    await sessions.loadSessions(circleId: widget.circleId);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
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
            onPressed: _showAddSessionSheet,
          ),
        ),
      ),
    );
  }
}
