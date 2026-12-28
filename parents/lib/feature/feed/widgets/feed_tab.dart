import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/day_label.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/feed/data/feed_event.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/feature/feed/presentation/feed_cubit.dart';
import 'package:masjid_parents/routing/routes.dart';

/// What happened to the children, newest first. Pressing one opens the part of
/// the child's page it is about.
class FeedTab extends StatelessWidget {
  const FeedTab({super.key});

  void _open(BuildContext context, FeedEvent event) {
    unawaited(context.read<FeedCubit>().read(event));
    final location = Routes.event(event.kind, event.childId);
    if (location != null) context.push(location);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<FeedCubit>();
    return ListStateView(
      state: cubit.state,
      onRefresh: cubit.refresh,
      onLoadMore: cubit.loadMore,
      loading: const LoadingIndicator(),
      emptyIcon: Icons.notifications_none_rounded,
      emptyText:
          'لا جديد بعد. هنا رسائل المسجد، وحضور أبنائك وتسميعهم '
          'واختباراتهم.',
      grouped: true,
      header: _ReadAll(cubit: cubit),
      itemBuilder: (context, event) =>
          _EventCard(event: event, onTap: () => _open(context, event)),
    );
  }
}

class _ReadAll extends StatelessWidget {
  const _ReadAll({required this.cubit});

  final FeedCubit cubit;

  Future<void> _readAll(BuildContext context) async {
    final failure = await cubit.readAll();
    if (failure != null && context.mounted) showFailure(context, failure);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: getIt<FeedRepository>().unread,
    builder: (context, unread, _) => unread == 0
        ? const SizedBox.shrink()
        : Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => _readAll(context),
              icon: const Icon(Icons.done_all_rounded),
              label: const Text('تحديد الكل كمقروء'),
            ),
          ),
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.onTap});

  final FeedEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, background, foreground) = switch (event.kind) {
      FeedKind.absence => (
        Icons.cancel_outlined,
        colors.dangerSurface,
        colors.dangerStrong,
      ),
      FeedKind.late => (
        Icons.schedule_rounded,
        colors.warningSurface,
        colors.warningStrong,
      ),
      FeedKind.attendanceCorrected => (
        Icons.event_available_outlined,
        colors.infoSurface,
        colors.infoStrong,
      ),
      FeedKind.recitation => (
        Icons.menu_book_outlined,
        colors.primarySurface,
        colors.primaryStrong,
      ),
      FeedKind.announcement => (
        Icons.campaign_outlined,
        colors.infoSurface,
        colors.infoStrong,
      ),
      FeedKind.exam => (
        Icons.quiz_outlined,
        colors.primarySurface,
        colors.primaryStrong,
      ),
      FeedKind.points => (
        Icons.star_outline_rounded,
        colors.accentSurface,
        colors.accentStrong,
      ),
      FeedKind.other => (
        Icons.notifications_outlined,
        colors.muted,
        colors.mutedForeground,
      ),
    };
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: background,
              child: Icon(icon, color: foreground),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    // What was not read yet is heavier, besides its dot.
                    style: AppTextStyle.row(context).copyWith(
                      fontWeight: event.isRead ? FontWeight.w500 : null,
                    ),
                  ),
                  Text(event.text, style: AppTextStyle.bodyMd(context)),
                  if (event.day case final day?)
                    Text(
                      dayLabel(day, getIt<Now>()()),
                      style: AppTextStyle.caption(context),
                    ),
                ],
              ),
            ),
            if (!event.isRead)
              Semantics(
                label: 'غير مقروء',
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: CircleAvatar(
                    radius: 5,
                    backgroundColor: colors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
