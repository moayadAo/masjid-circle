import 'package:flutter/widgets.dart';
import 'package:masjid/core/share/share_images.dart';
import 'package:masjid/feature/daily_report/data/model/daily_report_model.dart';
import 'package:masjid/feature/daily_report/presentation/pages/report_page_widget.dart';
import 'package:masjid_core/format/arabic_format.dart';

const int kStudentsPerPage = 10;

class ReportShareController {
  ReportShareController._();

  static Future<bool> captureAndShare({
    required BuildContext context,
    required List<DailyReportStudentModel> students,
    required String reportDate,
    required String circleName,
    required bool showStudentsWithoutRecitation,
  }) {
    final shown = [
      for (final student in students)
        if (showStudentsWithoutRecitation || !student.didNotReciteToday)
          student,
    ];
    final pages = inPages(shown, kStudentsPerPage);
    return shareAsImages(
      context,
      pages: [
        for (final (i, page) in pages.indexed)
          ReportPageWidget(
            students: page,
            reportDate: reportDate,
            circleName: circleName,
            pageNumber: i + 1,
            totalPages: pages.length,
            totalStudents: shown.length,
          ),
      ],
      fileName: 'report_$reportDate',
      text: 'تقرير التسميع اليومي – ${ltr(reportDate)}',
    );
  }
}
