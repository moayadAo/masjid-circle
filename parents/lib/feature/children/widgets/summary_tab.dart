import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/day_label.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/period/period_chips.dart';
import 'package:masjid_core/period/report_period.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_core/remote/remote_report.dart';
import 'package:masjid_core/ui/attendance_bar.dart';
import 'package:masjid_core/ui/figure_card.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/data/child_summary.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';

/// How the child did this week, this month, or in the whole cycle.
class SummaryTab extends StatefulWidget {
  const SummaryTab({super.key, required this.childId});

  final int childId;

  @override
  State<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<SummaryTab>
    with AutomaticKeepAliveClientMixin {
  static const _periods = [
    PeriodPreset.week,
    PeriodPreset.month,
    PeriodPreset.cycle,
  ];

  final DateTime _now = getIt<Now>()();
  late ReportPeriod _period = ReportPeriod.of(PeriodPreset.month, _now);

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocProvider(
      // Another period is another question: its answer starts empty.
      key: ValueKey(_period.preset),
      create: (_) => RemoteCubit<ChildSummary>(
        () => getIt<ChildrenRepository>().summary(widget.childId, _period),
      )..load(),
      child: RemoteReport<ChildSummary>(
        header: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: PeriodChips(
            period: _period,
            presets: _periods,
            onChanged: (period) => setState(() => _period = period),
          ),
        ),
        builder: (_, summary) => [
          _Attendance(summary: summary),
          const SizedBox(height: AppSpacing.md),
          _Recitation(summary: summary, now: _now),
          const SizedBox(height: AppSpacing.md),
          _Points(summary: summary),
        ],
      ),
    );
  }
}

class _Attendance extends StatelessWidget {
  const _Attendance({required this.summary});

  final ChildSummary summary;

  @override
  Widget build(BuildContext context) => FigureCard(
    title: 'الحضور',
    figure: summary.hasAttendance
        ? '${plainNumber(summary.attendanceRate)}%'
        : null,
    children: [
      if (summary.hasAttendance)
        AttendanceBar(counts: summary.attendance)
      else
        const _Line('لم يُسجَّل حضور في هذه الفترة'),
    ],
  );
}

class _Recitation extends StatelessWidget {
  const _Recitation({required this.summary, required this.now});

  final ChildSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final exams = [
      if (summary.examsPassed > 0) 'ناجح في ${_exams(summary.examsPassed)}',
      if (summary.examsFailed > 0) 'لم ينجح في ${_exams(summary.examsFailed)}',
    ];
    return FigureCard(
      title: 'التسميع',
      figure: summary.recitations == 0 ? null : _pages(summary.pages),
      children: [
        _Line(
          summary.recitations == 0
              ? 'لا تسميع في هذه الفترة'
              : 'في ${arabicCount(summary.recitations, one: 'تسميع واحد', two: 'تسميعين', few: 'تسميعات', many: 'تسميعًا')}',
        ),
        if (summary.lastRecitation case final day?)
          Fact('آخر تسميع', dayLabel(day, now)),
        Fact('الاختبارات', exams.isEmpty ? 'لا يوجد' : exams.join('، ')),
      ],
    );
  }

  static String _pages(num pages) => pages == pages.truncate()
      ? arabicCount(
          pages.truncate(),
          one: 'صفحة واحدة',
          two: 'صفحتان',
          few: 'صفحات',
          many: 'صفحة',
        )
      : '$pages صفحة';

  static String _exams(int count) => arabicCount(
    count,
    one: 'اختبار واحد',
    two: 'اختبارين',
    few: 'اختبارات',
    many: 'اختبارًا',
  );
}

class _Points extends StatelessWidget {
  const _Points({required this.summary});

  final ChildSummary summary;

  @override
  Widget build(BuildContext context) => FigureCard(
    title: 'النقاط',
    figure: '${summary.points}',
    children: [
      for (final MapEntry(key: source, value: points)
          in summary.pointsBySource.entries)
        Fact(_source(source), ltr('$points')),
      if (summary.rank case final rank?) Fact('الترتيب في الحلقة', '$rank'),
    ],
  );

  static String _source(String source) => switch (source) {
    'attendance' => 'الحضور',
    'recitation' => 'التسميع',
    'juz_exam' => 'الاختبارات',
    'manual_adjustment' => 'من الإدارة',
    'monthly_attendance_bonus' => 'المكافأة الشهرية',
    'teacher_reward' => 'مكافآت الأستاذ',
    'teacher_deduction' => 'خصم الأستاذ',
    _ => 'أخرى',
  };
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTextStyle.caption(context));
}
