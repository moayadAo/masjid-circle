import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/json_num.dart';
import 'package:masjid/core/share/share_images.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';

Future<bool> shareCircleReport(BuildContext context, CircleReport report) {
  final pages = inPages(report.students, CircleReportSheet.studentsPerPage);
  return shareAsImages(
    context,
    pages: [
      for (final (i, students) in pages.indexed)
        CircleReportSheet(
          report: report,
          students: students,
          page: i + 1,
          pages: pages.length,
        ),
    ],
    fileName: 'circle_report_${report.days.from}_${report.days.to}',
    text: 'تقرير ${report.circleName}، ${periodText(report.days)}',
  );
}

/// One page of the report as it is sent to others.
class CircleReportSheet extends StatelessWidget {
  const CircleReportSheet({
    super.key,
    required this.report,
    required this.students,
    required this.page,
    required this.pages,
  });

  static const studentsPerPage = 20;

  final CircleReport report;
  final List<StudentRow> students;
  final int page;
  final int pages;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Container(
      width: 720,
      color: context.colors.card,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'تقرير ${report.circleName}',
            style: AppTextStyle.headlineMd(
              context,
            ).copyWith(color: context.colors.primary, fontSize: 26),
          ),
          Text(periodText(report.days), style: AppTextStyle.bodyMd(context)),
          const SizedBox(height: AppSpacing.lg),
          if (page == 1) ...[
            _Totals(report: report),
            const SizedBox(height: AppSpacing.md),
            PagesByRating(pages: report.pagesByRating),
            const SizedBox(height: AppSpacing.lg),
          ],
          _StudentsTable(students: students),
          if (pages > 1) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'صفحة $page من $pages',
              textAlign: TextAlign.center,
              style: AppTextStyle.bodyMd(context),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Totals extends StatelessWidget {
  const _Totals({required this.report});

  final CircleReport report;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (value, label) in [
        (report.attendance.rateLabel, 'نسبة الحضور'),
        (plainNumber(report.pages), 'صفحات التسميع'),
        (
          '${report.juzExams.passed + report.awqafExams.passed}',
          'اختبارات ناجحة',
        ),
        ('${report.withoutRecitation}', 'طلاب دون تسميع'),
        ('${report.points}', 'مجموع النقاط'),
      ])
        Expanded(
          child: Column(
            children: [
              Text(
                value,
                style: AppTextStyle.headlineMd(
                  context,
                ).copyWith(color: context.colors.primary, fontSize: 28),
              ),
              Text(label, style: AppTextStyle.bodyMd(context)),
            ],
          ),
        ),
    ],
  );
}

class _StudentsTable extends StatelessWidget {
  const _StudentsTable({required this.students});

  final List<StudentRow> students;

  @override
  Widget build(BuildContext context) {
    TableRow row(List<String> cells, {bool header = false}) => TableRow(
      decoration: BoxDecoration(color: header ? context.colors.primary : null),
      children: [
        for (final (i, cell) in cells.indexed)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Text(
              cell,
              textAlign: i == 1 ? TextAlign.start : TextAlign.center,
              style: AppTextStyle.bodyMd(context).copyWith(
                color: header
                    ? context.colors.onPrimary
                    : context.colors.foreground,
                fontWeight: header ? FontWeight.w600 : null,
              ),
            ),
          ),
      ],
    );
    return Table(
      border: TableBorder(
        horizontalInside: BorderSide(color: context.colors.border),
        bottom: BorderSide(color: context.colors.border),
      ),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {0: FlexColumnWidth(), 1: FlexColumnWidth(4)},
      defaultColumnWidth: const FlexColumnWidth(1.6),
      children: [
        row(const [
          '#',
          'الطالب',
          'الحضور',
          'الصفحات',
          'الاختبارات',
          'النقاط',
        ], header: true),
        for (final student in students)
          row([
            '${student.rank}',
            student.name,
            student.attendance.rateLabel,
            plainNumber(student.pages),
            '${student.examsPassed}',
            '${student.points}',
          ]),
      ],
    );
  }
}
