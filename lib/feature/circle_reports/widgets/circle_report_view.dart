import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';
import 'package:masjid/shared/ui/student_status_badge.dart';

/// The numbers of a circle, then its students.
class CircleReportView extends StatefulWidget {
  const CircleReportView({
    super.key,
    required this.report,
    required this.onStudent,
  });

  final CircleReport report;
  final ValueChanged<StudentRow> onStudent;

  @override
  State<CircleReportView> createState() => _CircleReportViewState();
}

class _CircleReportViewState extends State<CircleReportView> {
  var _order = StudentOrder.points;
  var _onlyWithoutRecitation = false;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final onlyWithout = _onlyWithoutRecitation && report.withoutRecitation > 0;
    final students = _order.sort([
      for (final student in report.students)
        if (!onlyWithout || student.didNotRecite) student,
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KpiGrid(
          cards: [
            KpiCard(
              value: report.attendance.rateLabel,
              label: 'نسبة الحضور',
              detail: attendanceText(report.attendance),
            ),
            KpiCard(
              value: plainNumber(report.pages),
              label: 'صفحات التسميع',
              detail: 'مرات التسميع: ${report.recitations}',
            ),
            KpiCard(
              value: '${report.juzExams.passed + report.awqafExams.passed}',
              label: 'اختبارات ناجحة',
              detail:
                  'أجزاء ${report.juzExams.passed} من ${report.juzExams.count}، '
                  'أوقاف ${report.awqafExams.passed} من ${report.awqafExams.count}',
            ),
            KpiCard(value: '${report.points}', label: 'مجموع النقاط'),
            KpiCard(
              value: '${report.withoutRecitation}',
              label: 'طلاب دون تسميع',
              selected: onlyWithout,
              onTap: report.withoutRecitation == 0
                  ? null
                  : () => setState(
                      () => _onlyWithoutRecitation = !_onlyWithoutRecitation,
                    ),
            ),
            KpiCard(
              value: '${report.enrolled}',
              label: 'طلاب الحلقة',
              detail: 'جلسات الحضور: ${report.sessions}',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ReportSection(
          title: 'الصفحات حسب التقييم',
          children: [PagesByRating(pages: report.pagesByRating)],
        ),
        ReportSection(
          title: onlyWithout ? 'طلاب دون تسميع' : 'الطلاب',
          children: [
            SegmentedButton<StudentOrder>(
              showSelectedIcon: false,
              segments: [
                for (final order in StudentOrder.values)
                  ButtonSegment(value: order, label: Text(order.label)),
              ],
              selected: {_order},
              onSelectionChanged: (order) =>
                  setState(() => _order = order.single),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final student in students)
              _StudentTile(
                student: student,
                onTap: () => widget.onStudent(student),
              ),
          ],
        ),
      ],
    );
  }
}

class _StudentTile extends StatelessWidget {
  const _StudentTile({required this.student, required this.onTap});

  final StudentRow student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: context.colors.mutedForeground, fontSize: 13);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${student.rank}',
                style: AppTextStyle.headlineMd(
                  context,
                ).copyWith(color: context.colors.primary, fontSize: 17),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        student.name,
                        style: AppTextStyle.labelLg(context, null, 15),
                      ),
                      if (!student.isActive)
                        StudentStatusBadge(status: student.status),
                    ],
                  ),
                  Wrap(
                    spacing: AppSpacing.md,
                    children: [
                      Text('النقاط ${student.points}', style: muted),
                      Text(
                        'الحضور ${student.attendance.rateLabel}',
                        style: muted,
                      ),
                      Text(
                        'الصفحات ${plainNumber(student.pages)}',
                        style: muted,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward,
              color: context.colors.mutedForeground,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
