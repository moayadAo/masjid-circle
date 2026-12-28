import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/day_label.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/ui/page_mark.dart';
import 'package:masjid_core/ui/points_row.dart';
import 'package:masjid_core/ui/rating_badge.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';
import 'package:masjid_core/widgets/status_chip.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/data/child_records.dart';
import 'package:masjid_parents/feature/children/presentation/records_cubit.dart';

String _day(String date) => dayLabel(date, getIt<Now>()());

class AttendanceTab extends StatelessWidget {
  const AttendanceTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<RecordsCubit<Attendance>>();
    return ListStateView(
      state: cubit.state,
      onRefresh: cubit.refresh,
      onLoadMore: cubit.loadMore,
      loading: const LoadingIndicator(),
      emptyIcon: Icons.event_available_outlined,
      emptyText: 'لم يُسجَّل حضور بعد',
      grouped: true,
      itemBuilder: (context, record) {
        final style = AttendanceStyle.values.asNameMap()[record.status];
        return AppRow(
          title: _day(record.date),
          lines: [?record.circle],
          trailing: StatusChip(
            label: record.label,
            icon: style?.icon,
            background: style?.background(context.colors),
            foreground: style?.foreground(context.colors),
          ),
        );
      },
    );
  }
}

/// By day, with the pages of each: that is what parents ask about at home.
class RecitationsTab extends StatelessWidget {
  const RecitationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<RecordsCubit<Recitation>>();
    final state = cubit.state;
    final items = state.items;
    return ListStateView(
      state: ListState(
        items: items == null
            ? null
            : RecitationDay.of(items, hasMore: state.hasNext),
        loadingMore: state.loadingMore,
        hasNext: state.hasNext,
        failure: state.failure,
      ),
      onRefresh: cubit.refresh,
      onLoadMore: cubit.loadMore,
      loading: const LoadingIndicator(),
      emptyIcon: Icons.menu_book_outlined,
      emptyText: 'لا تسميع بعد',
      itemBuilder: (context, day) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            _day(day.date),
            trailing: switch (day.pages) {
              final pages? when pages > 0 => Text(
                'عدد الصفحات: ${plainNumber(pages)}',
                style: AppTextStyle.caption(context),
              ),
              _ => null,
            },
          ),
          AppGroup(
            children: [
              for (final item in day.items)
                AppRow(
                  leading: item.isPages
                      ? PageMark.ofLabel(item.range)
                      : const PageMark.unnumbered(),
                  title: item.range,
                  lines: [
                    if (item.points != 0) pointsCount(item.points),
                    ?item.circle,
                  ],
                  trailing: RatingBadge(rating: item.rating),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ExamsTab extends StatelessWidget {
  const ExamsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<RecordsCubit<Exam>>();
    return ListStateView(
      state: cubit.state,
      onRefresh: cubit.refresh,
      onLoadMore: cubit.loadMore,
      loading: const LoadingIndicator(),
      emptyIcon: Icons.quiz_outlined,
      emptyText: 'لا اختبارات بعد',
      grouped: true,
      itemBuilder: (context, exam) => AppRow(
        title: exam.range,
        lines: [
          exam.isAwqaf ? 'اختبار الأوقاف' : 'اختبار المسجد',
          _day(exam.date),
          if (exam.score case final score?) 'العلامة: $score',
          if (exam.points != 0) pointsCount(exam.points),
        ],
        trailing: _result(context, exam),
      ),
    );
  }

  static Widget? _result(BuildContext context, Exam exam) {
    if (exam.rating case final rating?) return RatingBadge(rating: rating);
    return switch (exam.passed) {
      true => StatusChip(
        label: 'ناجح',
        background: context.colors.successSurface,
        foreground: context.colors.successStrong,
      ),
      false => StatusChip(
        label: 'لم ينجح',
        background: context.colors.dangerSurface,
        foreground: context.colors.dangerStrong,
      ),
      null => null,
    };
  }
}

class PointsTab extends StatelessWidget {
  const PointsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PointsCubit>();
    return ListStateView(
      state: cubit.state,
      onRefresh: cubit.refresh,
      onLoadMore: cubit.loadMore,
      loading: const LoadingIndicator(),
      emptyIcon: Icons.star_outline_rounded,
      emptyText: 'لا نقاط بعد',
      grouped: true,
      header: switch (cubit.balance) {
        final balance? => _Balance(balance: balance),
        null => null,
      },
      itemBuilder: (context, entry) => PointsRowCard(
        trailing: SignedPoints(points: entry.points),
        children: [
          Text(entry.source, style: AppTextStyle.row(context)),
          if (entry.description case final text?)
            Text(text, style: AppTextStyle.caption(context)),
          if (entry.reason case final reason?)
            Text('السبب: $reason', style: AppTextStyle.caption(context)),
          Text(_day(entry.date), style: AppTextStyle.caption(context)),
        ],
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.balance});

  final PointsBalance balance;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('مجموع النقاط', style: AppTextStyle.caption(context)),
        Text('${balance.total}', style: AppTextStyle.figure(context)),
        if (balance.carriedIn != 0)
          Text(
            'منها ${ltr('${balance.carriedIn}')} منقولة من قبل',
            style: AppTextStyle.caption(context),
          ),
      ],
    ),
  );
}
