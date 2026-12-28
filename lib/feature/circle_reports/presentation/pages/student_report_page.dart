import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/circle_reports/data/circle_reports_service.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/period/report_period.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_core/remote/remote_report.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/ui/figure_card.dart';
import 'package:masjid_core/ui/labels.dart';
import 'package:masjid_core/ui/page_mark.dart';
import 'package:masjid_core/ui/rating_badge.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/status_chip.dart';

class StudentReportArgs {
  const StudentReportArgs({required this.name, required this.period});

  final String name;
  final ReportPeriod period;
}

/// One student over the days chosen in the circle's report.
class StudentReportPage extends StatelessWidget {
  const StudentReportPage({
    super.key,
    required this.circleId,
    required this.studentId,
    required this.args,
  });

  final int circleId;
  final int studentId;
  final StudentReportArgs args;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => RemoteCubit<StudentReport>(
      () => getIt<CircleReportsService>().student(
        circleId,
        studentId,
        args.period,
      ),
    )..load(),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: PageAppBar(title: args.name),
        body: RemoteReport<StudentReport>(
          builder: (context, report) => [
            _Header(report: report),
            const SizedBox(height: AppSpacing.md),
            _points(report),
            const SizedBox(height: AppSpacing.md),
            AttendanceFigure(counts: report.attendance),
            const SizedBox(height: AppSpacing.md),
            FigureCard(
              title: 'صفحات التسميع',
              figure: plainNumber(report.pages),
              children: [PagesByRating(pages: report.pagesByRating)],
            ),
            ..._happened('آخر التسميعات', [
              for (final recitation in report.lastRecitations)
                _Line(
                  what: recitation.type == 'pages'
                      ? 'صفحات ${recitation.what ?? ''}'
                      : recitation.what ?? '',
                  mark: recitation.type == 'pages'
                      ? PageMark.ofLabel(recitation.what ?? '')
                      : const PageMark.unnumbered(),
                  event: recitation,
                  result: RatingBadge(rating: recitation.result),
                ),
            ]),
            ..._happened('الاختبارات', [
              for (final exam in report.exams)
                _Line(
                  what:
                      '${ExamType.parse(exam.type).label}، ${exam.what ?? ''}',
                  event: exam,
                  score: scoreLabel(exam.score, exam.maxScore),
                  result: RatingBadge(rating: exam.result),
                ),
            ]),
            ..._happened('آخر الجلسات', [
              for (final session in report.lastSessions)
                AppRow(
                  title: shownDay(session.date),
                  lines: [if (session.points != 0) _pointsText(session.points)],
                  trailing: _attendance(context, session.result),
                ),
            ]),
          ],
        ),
      ),
    ),
  );

  static Widget _attendance(BuildContext context, String status) {
    final style = AttendanceStyle.values.asNameMap()[status];
    return StatusChip(
      label: attendanceLabel(status),
      icon: style?.icon,
      background: style?.background(context.colors),
      foreground: style?.foreground(context.colors),
    );
  }

  List<Widget> _happened(String title, List<Widget> rows) => [
    if (rows.isNotEmpty) ...[
      const SizedBox(height: AppSpacing.sm),
      SectionTitle(title),
      AppGroup(children: rows),
    ],
  ];

  Widget _points(StudentReport report) => FigureCard(
    title: 'النقاط',
    figure: '${report.points}',
    children: [
      for (final MapEntry(:key, :value) in report.pointsBySource.entries)
        if (value != 0) Fact(_sourceLabel(key), ltr('$value')),
      AccessBuilder(
        builder: (context, access) =>
            RouteAccess.allows(Routes.pointsLedger, access)
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => context.push(
                    Routes.pointsLedgerPath(studentId),
                    extra: args.name,
                  ),
                  child: const Text('سجل النقاط كاملًا'),
                ),
              )
            : const SizedBox.shrink(),
      ),
    ],
  );
}

String _pointsText(int points) => 'النقاط: ${ltr('$points')}';

String _sourceLabel(String source) => switch (source) {
  'recitation_points' => 'التسميع',
  'juz_exam_points' => 'الاختبارات',
  'attendance_points' => 'الحضور',
  'monthly_multiplier_points' => 'المكافأة الشهرية',
  'manual_points' => 'من الإدارة',
  'teacher_reward_points' => 'مكافآت الأستاذ',
  'teacher_deduction_points' => 'خصم الأستاذ',
  _ => 'أخرى',
};

class _Header extends StatelessWidget {
  const _Header({required this.report});

  final StudentReport report;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.md,
    runSpacing: AppSpacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(report.circleName, style: AppTextStyle.row(context)),
      Text(shownPeriod(report.days), style: AppTextStyle.caption(context)),
      if (report.status != 'active') StudentStatusBadge(status: report.status),
    ],
  );
}

/// What was recited or examined, and how it went.
class _Line extends StatelessWidget {
  const _Line({
    required this.what,
    required this.event,
    required this.result,
    this.score,
    this.mark,
  });

  final String what;
  final ReportEvent event;
  final Widget result;
  final String? score;
  final Widget? mark;

  @override
  Widget build(BuildContext context) => AppRow(
    leading: mark,
    title: what,
    lines: [
      [
        shownDay(event.date),
        ?score,
        if (event.points != 0) _pointsText(event.points),
      ].join('، '),
    ],
    trailing: result,
  );
}
