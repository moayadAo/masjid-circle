import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_sessions_cubit.dart';
import 'package:masjid/feature/attendance/widgets/attendance_session_card_shimmer.dart';
import 'package:masjid/feature/attendance/widgets/attendance_session_card_widget.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/list_state_view.dart';

class AttendanceSessionsTab extends StatelessWidget {
  const AttendanceSessionsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AttendanceSessionsCubit>();
    return BlocBuilder<
      AttendanceSessionsCubit,
      ListState<AttendanceSessionModel>
    >(
      builder: (context, state) => ListStateView(
        state: state,
        onRefresh: cubit.refresh,
        onLoadMore: cubit.loadMore,
        loading: const AttendanceSessionListShimmer(),
        emptyIcon: Icons.fact_check_outlined,
        emptyText: 'لا توجد جلسات سابقة',
        grouped: true,
        itemBuilder: (context, session) => AttendanceSessionCardWidget(
          session: session,
          onTap: () async {
            await context.push(Routes.attendanceSessionPath(session.localId));
            if (!cubit.isClosed) await cubit.refresh();
          },
        ),
      ),
    );
  }
}
