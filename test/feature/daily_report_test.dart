import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/feature/daily_report/data/model/daily_report_model.dart';
import 'package:masjid/feature/daily_report/widgets/report_rating_chip.dart';

import '../support/harness.dart';

void main() {
  DailyReportRecitationEntry entry(Object? segments) =>
      DailyReportRecitationEntry.fromJson({
        'recitation_type': 'pages',
        'pages': [570, 571],
        'segments': ?segments,
      });

  Future<void> show(WidgetTester tester, DailyReportRecitationEntry entry) =>
      pumpScreen(
        tester,
        ReportRatingChip(entry: entry, rating: ReportRating.good),
      );

  testWidgets('T6: half pages are named as the server names them', (
    tester,
  ) async {
    await show(
      tester,
      entry([
        {'label': '570 – 571 (النصف الأول)', 'pages_count': 1.5},
      ]),
    );
    expect(find.text('ص 570 – 571 (النصف الأول)'), findsOneWidget);
  });

  testWidgets('T6: without segments the pages are grouped', (tester) async {
    await show(tester, entry(null));
    expect(find.text('ص 570–571'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('T4: an Awqaf exam counts as having recited that day', (
    tester,
  ) async {
    DailyReportStudentModel student(List<Object> exams) =>
        DailyReportStudentModel.fromJson({
          'student_id': 1,
          'recitations_by_rating': {'excellent': <Object>[]},
          'awqaf_exams': exams,
        });
    expect(student([]).didNotReciteToday, isTrue);
    final taken = student([
      {
        'range_label': 'الأجزاء 28–30',
        'score': 92,
        'max_score': 100,
        'rating': 'excellent',
      },
    ]);
    expect(taken.didNotReciteToday, isFalse);
    await show(tester, taken.recitationsByRating.excellent.single);
    expect(
      find.text('أوقاف، الأجزاء 28–30، ${ltr('92 / 100')}'),
      findsOneWidget,
    );
  });
}
