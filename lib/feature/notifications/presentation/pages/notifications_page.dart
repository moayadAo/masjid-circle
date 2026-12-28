import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/notifications/data/model/app_notification.dart';
import 'package:masjid/feature/notifications/data/notifications_repository.dart';
import 'package:masjid/feature/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:masjid/feature/notifications/widgets/notification_card.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// The user's inbox. A line about a student opens that student.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  /// Null when pressing [n] would do nothing.
  VoidCallback? _onTap(BuildContext context, AppNotification n) {
    final location = n.isRevoked
        ? null
        : n.target.locationFor(UserSession.access);
    if (location == null && n.isRead) return null;
    return () {
      unawaited(context.read<NotificationsCubit>().read(n));
      if (location != null) {
        AppRouter.openNotified(location, extra: n.target.studentName);
      }
    };
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => NotificationsCubit(repository: getIt())..load(),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: const PageAppBar(title: 'الإشعارات'),
        body: BlocBuilder<NotificationsCubit, ListState<AppNotification>>(
          builder: (context, state) {
            final cubit = context.read<NotificationsCubit>();
            final now = DateTime.now();
            return ListStateView(
              state: state,
              onRefresh: cubit.refresh,
              onLoadMore: cubit.loadMore,
              loading: const Center(child: LoadingIndicator()),
              emptyText: cubit.unreadOnly
                  ? 'لا إشعارات غير مقروءة'
                  : 'لا إشعارات بعد. هنا رسائل إدارة المسجد، وتذكير الحضور، '
                        'وما سجّله غيرك لطلابك.',
              spacing: AppSpacing.sm,
              grouped: true,
              header: _Toolbar(cubit: cubit),
              itemBuilder: (context, n) => NotificationCard(
                notification: n,
                now: now,
                onTap: _onTap(context, n),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.cubit});

  final NotificationsCubit cubit;

  Future<void> _readAll(BuildContext context) async {
    final failure = await cubit.readAll();
    if (failure != null && context.mounted) showFailure(context, failure);
  }

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.sm,
    children: [
      FilterChip(
        label: const Text('غير المقروءة'),
        selected: cubit.unreadOnly,
        onSelected: (only) => cubit.showUnreadOnly(only: only),
      ),
      ValueListenableBuilder(
        valueListenable: getIt<NotificationsRepository>().unread,
        builder: (context, unread, _) => TextButton.icon(
          onPressed: unread == 0 ? null : () => _readAll(context),
          icon: const Icon(Icons.done_all_rounded),
          label: const Text('تحديد الكل كمقروء'),
        ),
      ),
    ],
  );
}
