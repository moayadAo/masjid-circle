import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/ui/figure_card.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_group.dart';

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
    const gap = SizedBox(height: AppSpacing.md);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AttendanceFigure(
          counts: report.attendance,
          more: [
            Fact('جلسات الحضور', '${report.sessions}'),
            Fact('طلاب الحلقة', '${report.enrolled}'),
          ],
        ),
        gap,
        FigureCard(
          title: 'صفحات التسميع',
          figure: plainNumber(report.pages),
          children: [
            PagesByRating(pages: report.pagesByRating),
            Fact('مرات التسميع', '${report.recitations}'),
          ],
        ),
        gap,
        FigureCard(
          title: 'النقاط',
          figure: '${report.points}',
          children: [
            Fact('اختبارات الأجزاء', _passed(report.juzExams)),
            Fact('اختبارات الأوقاف', _passed(report.awqafExams)),
          ],
        ),
        gap,
        const SectionTitle('الطلاب'),
        SegmentedButton<StudentOrder>(
          showSelectedIcon: false,
          segments: [
            for (final order in StudentOrder.values)
              ButtonSegment(value: order, label: Text(order.label)),
          ],
          selected: {_order},
          onSelectionChanged: (order) => setState(() => _order = order.single),
        ),
        if (report.withoutRecitation > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterChip(
              label: Text('دون تسميع: ${report.withoutRecitation}'),
              selected: onlyWithout,
              onSelected: (only) =>
                  setState(() => _onlyWithoutRecitation = only),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        AppGroup(
          children: [
            for (final student in students)
              _StudentLine(
                student: student,
                onTap: () => widget.onStudent(student),
              ),
          ],
        ),
      ],
    );
  }

  static String _passed(ExamCounts exams) =>
      exams.count == 0 ? 'لا يوجد' : 'نجح ${exams.passed} من ${exams.count}';
}

class _StudentLine extends StatelessWidget {
  const _StudentLine({required this.student, required this.onTap});

  final StudentRow student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppRow(
    title: student.name,
    lines: [
      'النقاط ${student.points}، الحضور ${student.attendance.rateLabel}، '
          'الصفحات ${plainNumber(student.pages)}',
    ],
    leading: SizedBox(
      width: 28,
      child: Text(
        '${student.rank}',
        textAlign: TextAlign.center,
        style: AppTextStyle.title(
          context,
        ).copyWith(color: context.colors.mutedForeground),
      ),
    ),
    trailing: student.isActive
        ? null
        : StudentStatusBadge(status: student.status),
    onTap: onTap,
  );
}
