import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/lists/list_state.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/list_state_view.dart';
import 'package:masjid/feature/auth/widgets/logout_confirm_dialog.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/widgets/circle_card_shimmer.dart';
import 'package:masjid/feature/circles/widgets/circle_card_widget.dart';
import 'package:masjid/feature/home/main_teacher_nav_bar.dart';
import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';
import 'package:masjid/routing/app_router.dart';

class MyCirclesPage extends StatelessWidget {
  const MyCirclesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CirclesCubit(repository: getIt())..load(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColor.background,
          appBar: AppBar(
            backgroundColor: AppColor.surfaceContainerLowest,
            elevation: 0,
            title: Text(
              'حلقاتي',
              style: AppTextStyle.headlineMd(
                context,
              ).copyWith(color: AppColor.primary),
            ),
            centerTitle: false,
            actions: [
              const SyncBadge(),
              IconButton(
                icon: const Icon(Icons.logout, color: AppColor.primary),
                tooltip: 'تسجيل الخروج',
                onPressed: () => showLogoutConfirmDialog(context),
              ),
            ],
          ),
          body: BlocBuilder<CirclesCubit, ListState<CircleSummary>>(
            builder: (context, state) => ListStateView(
              state: state,
              onRefresh: context.read<CirclesCubit>().refresh,
              loading: const CircleListShimmer(),
              emptyText: UserSession.access.hasActiveCycle
                  ? 'لا توجد حلقات مسندة إليك'
                  : 'لا توجد دورة فعّالة حاليًا',
              itemBuilder: (context, circle) {
                final card = CircleCardWidget(
                  circle: circle,
                  onTap: () => context.push(
                    circle.isHelper
                        ? Routes.helperCirclePath(circle.id)
                        : Routes.circleDetailsPath(circle.id),
                    extra: circle.name,
                  ),
                );
                final firstHelped = state.items
                    ?.where((c) => c.isHelper)
                    .firstOrNull;
                return circle == firstHelped
                    ? _HelpedCircles(first: card)
                    : card;
              },
            ),
          ),
          bottomNavigationBar: const MainTeacherNavBar(currentIndex: 0),
        ),
      ),
    );
  }
}

/// The title above the circles the teacher only helps in.
class _HelpedCircles extends StatelessWidget {
  const _HelpedCircles({required this.first});

  final Widget first;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('حلقات أساعد فيها', style: AppTextStyle.headlineMd(context)),
      const SizedBox(height: AppSpacing.xs),
      Text(
        'لتسجيل التسميع فقط',
        style: AppTextStyle.bodyMd(
          context,
        ).copyWith(color: AppColor.onSurfaceVariant),
      ),
      const SizedBox(height: AppSpacing.md),
      first,
    ],
  );
}
