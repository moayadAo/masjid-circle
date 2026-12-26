import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/core/widgets/page_app_bar.dart';
import 'package:masjid/feature/circle_reports/data/circle_reports_service.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/data/model/report_period.dart';
import 'package:masjid/feature/circle_reports/widgets/remote_report.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/ui/student_status_badge.dart';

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
          builder: (_, report) => [
            _Header(report: report),
            const SizedBox(height: AppSpacing.md),
            _points(report),
            _attendance(report),
            _recitations(report),
            _exams(report),
          ],
        ),
      ),
    ),
  );

  Widget _points(StudentReport report) => ReportSection(
    title: 'النقاط: ${report.points}',
    children: [
      for (final MapEntry(:key, :value) in report.pointsBySource.entries)
        if (value != 0) _Line(what: _sourceLabel(key), result: '$value'),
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

  Widget _attendance(StudentReport report) => ReportSection(
    title: 'الحضور: ${report.attendance.rateLabel}',
    children: [
      Text(attendanceText(report.attendance)),
      for (final session in report.lastSessions)
        _Line(
          what: session.date,
          result: attendanceLabel(session.result),
          points: session.points,
        ),
    ],
  );

  Widget _recitations(StudentReport report) => ReportSection(
    title: 'صفحات التسميع: ${plainNumber(report.pages)}',
    children: [
      PagesByRating(pages: report.pagesByRating),
      const SizedBox(height: AppSpacing.sm),
      for (final recitation in report.lastRecitations)
        _Line(
          what: recitation.type == 'pages'
              ? 'صفحات ${recitation.what ?? ''}'
              : recitation.what ?? '',
          date: recitation.date,
          result: ratingLabel(recitation.result),
          points: recitation.points,
        ),
    ],
  );

  Widget _exams(StudentReport report) => ReportSection(
    title: 'الاختبارات: ${report.exams.length}',
    children: [
      if (report.exams.isEmpty) const Text('لا توجد اختبارات في هذه الفترة'),
      for (final exam in report.exams)
        _Line(
          what: '${ExamType.parse(exam.type).label}، ${exam.what ?? ''}',
          date: exam.date,
          result: [
            ratingLabel(exam.result),
            ?scoreLabel(exam.score, exam.maxScore),
          ].join('، '),
          points: exam.points,
        ),
    ],
  );
}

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
      Text(report.circleName, style: AppTextStyle.labelLg(context, null, 15)),
      Text(periodText(report.days), style: AppTextStyle.bodyMd(context)),
      if (report.status != 'active') StudentStatusBadge(status: report.status),
    ],
  );
}

/// What happened, how it went, and what it earned.
class _Line extends StatelessWidget {
  const _Line({
    required this.what,
    required this.result,
    this.date,
    this.points = 0,
  });

  final String what;
  final String? date;
  final String result;
  final int points;

  @override
  Widget build(BuildContext context) {
    final body = AppTextStyle.bodyMd(context).copyWith(fontSize: 14);
    final muted = body.copyWith(
      color: context.colors.mutedForeground,
      fontSize: 12,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(what, style: body),
                if (date case final date?) Text(date, style: muted),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  result,
                  textAlign: TextAlign.end,
                  style: body.copyWith(fontWeight: FontWeight.w600),
                ),
                if (points != 0) Text('النقاط $points', style: muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
