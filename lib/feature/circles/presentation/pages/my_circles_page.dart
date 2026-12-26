import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/presentation/cubit/today_cubit.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/feature/circles/widgets/circle_card_shimmer.dart';
import 'package:masjid/feature/circles/widgets/circle_card_widget.dart';
import 'package:masjid/feature/home/home_menu.dart';
import 'package:masjid/feature/home/main_teacher_nav_bar.dart';
import 'package:masjid/feature/notifications/widgets/notification_bell.dart';
import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';

class MyCirclesPage extends StatelessWidget {
  const MyCirclesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CirclesCubit(repository: getIt())..load()),
        BlocProvider(create: (_) => TodayCubit(repository: getIt())..watch()),
      ],
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: const PageAppBar(
            title: 'حلقاتي',
            actions: [NotificationBell(), SyncBadge(), HomeMenu()],
          ),
          body: const _Circles(),
          bottomNavigationBar: const MainTeacherNavBar(
            current: HomeArea.circles,
          ),
        ),
      ),
    );
  }
}

class _Circles extends StatefulWidget {
  const _Circles();

  @override
  State<_Circles> createState() => _CirclesState();
}

class _CirclesState extends State<_Circles> {
  TodayCubit get _today => context.read();

  // Opened this morning, "today" is not yesterday any more.
  late final _lifecycle = AppLifecycleListener(onResume: () => _today.watch());

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    unawaited(_today.watch());
    await context.read<CirclesCubit>().refresh();
  }

  void _onOpened(BuildContext context, TodayState state) {
    switch (state.opened!) {
      case SessionStarted(:final session) || SessionExists(:final session):
        context.push(Routes.attendanceSessionPath(session.localId));
      case SessionNotStarted(:final failure):
        showFailure(context, failure);
    }
  }

  void _openCircle(CircleSummary circle, {CircleTab? tab}) => context.push(
    circle.isHelper
        ? Routes.helperCirclePath(circle.id)
        : Routes.circleDetailsPath(circle.id, tab: tab?.name),
    extra: circle.name,
  );

  @override
  Widget build(BuildContext context) => AccessBuilder(
    builder: (context, access) => BlocConsumer<TodayCubit, TodayState>(
      listenWhen: (_, now) => now.opened != null,
      listener: _onOpened,
      builder: (context, today) =>
          BlocBuilder<CirclesCubit, ListState<CircleSummary>>(
            builder: (context, circles) => ListStateView(
              state: circles,
              onRefresh: _refresh,
              loading: const CircleListShimmer(),
              emptyIcon: Icons.groups_outlined,
              emptyText: UserSession.access.hasActiveCycle
                  ? 'لا توجد حلقات مسندة إليك'
                  : 'لا توجد دورة فعّالة حاليًا',
              itemBuilder: (context, circle) {
                final card = _card(circle, today, access);
                final firstHelped = circles.items
                    ?.where((c) => c.isHelper)
                    .firstOrNull;
                return circle == firstHelped
                    ? _HelpedCircles(first: card)
                    : card;
              },
            ),
          ),
    ),
  );

  Widget _card(CircleSummary circle, TodayState today, AccessContext access) =>
      CircleCardWidget(
        circle: circle,
        today: today.day,
        attendance: today.byCircle[circle.id],
        opening: today.opening == circle.id,
        onTap: () => _openCircle(circle),
        onAttendance: !circle.isHelper && access.can('can_take_attendance')
            ? () => _today.open(circle.id)
            : null,
        onRecite: access.can('can_create_recitation')
            ? () => _openCircle(circle, tab: CircleTab.students)
            : null,
      );
}

/// The title above the circles the teacher only helps in.
class _HelpedCircles extends StatelessWidget {
  const _HelpedCircles({required this.first});

  final Widget first;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'حلقات أساعد فيها',
        style: AppTextStyle.headlineMd(context).copyWith(fontSize: 18),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        'لتسجيل التسميع فقط',
        style: AppTextStyle.bodyMd(
          context,
        ).copyWith(color: context.colors.mutedForeground),
      ),
      const SizedBox(height: AppSpacing.md),
      first,
    ],
  );
}
