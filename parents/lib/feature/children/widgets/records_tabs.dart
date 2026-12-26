import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/ui/points_row.dart';
import 'package:masjid_core/ui/rating_badge.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';
import 'package:masjid_core/widgets/status_chip.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/data/child_records.dart';
import 'package:masjid_parents/feature/children/presentation/records_cubit.dart';
import 'package:masjid_parents/shared/day_label.dart';

String _day(String date) => dayLabel(date, getIt<Now>()());

TextStyle _small(BuildContext context) => AppTextStyle.bodyMd(
  context,
).copyWith(color: context.colors.mutedForeground, fontSize: 13);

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
      spacing: AppSpacing.sm,
      itemBuilder: (context, record) {
        final style = AttendanceStyle.values.asNameMap()[record.status];
        return AppCard(
          child: _Row(
            title: _day(record.date),
            lines: [?record.circle],
            trailing: StatusChip(
              label: record.label,
              icon: style?.icon,
              background: style?.background(context.colors),
              foreground: style?.foreground(context.colors),
            ),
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
      itemBuilder: (context, day) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  _day(day.date),
                  style: AppTextStyle.labelLg(context, null, 15),
                ),
                if (day.pages case final pages? when pages > 0)
                  Text(
                    'عدد الصفحات: ${plainNumber(pages)}',
                    style: _small(context),
                  ),
              ],
            ),
            for (final item in day.items) ...[
              const Divider(height: AppSpacing.lg),
              _Row(
                title: item.range,
                lines: [
                  if (item.points != 0) pointsCount(item.points),
                  ?item.circle,
                ],
                trailing: RatingBadge(rating: item.rating),
              ),
            ],
          ],
        ),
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
      spacing: AppSpacing.sm,
      itemBuilder: (context, exam) => AppCard(
        child: _Row(
          title: exam.range,
          lines: [
            exam.isAwqaf ? 'اختبار الأوقاف' : 'اختبار المسجد',
            _day(exam.date),
            if (exam.score case final score?) 'العلامة: $score',
            if (exam.points != 0) pointsCount(exam.points),
          ],
          trailing: _result(context, exam),
        ),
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
      spacing: AppSpacing.sm,
      header: switch (cubit.balance) {
        final balance? => _Balance(balance: balance),
        null => null,
      },
      itemBuilder: (context, entry) => PointsRowCard(
        trailing: SignedPoints(points: entry.points),
        children: [
          Text(entry.source, style: AppTextStyle.labelLg(context, null, 15)),
          if (entry.description case final text?)
            Text(text, style: _small(context)),
          if (entry.reason case final reason?)
            Text('السبب: $reason', style: _small(context)),
          Text(_day(entry.date), style: _small(context)),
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
        Text('مجموع النقاط', style: _small(context)),
        Text(
          '${balance.total}',
          style: AppTextStyle.headlineLg(
            context,
          ).copyWith(color: context.colors.primary),
        ),
        if (balance.carriedIn != 0)
          Text(
            'منها ${ltr('${balance.carriedIn}')} منقولة من قبل',
            style: _small(context),
          ),
      ],
    ),
  );
}

/// What it was, more about it, and how it went.
class _Row extends StatelessWidget {
  const _Row({required this.title, required this.lines, this.trailing});

  final String title;
  final List<String> lines;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyle.labelLg(context, null, 15)),
            for (final line in lines) Text(line, style: _small(context)),
          ],
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: AppSpacing.sm),
        trailing!,
      ],
    ],
  );
}
