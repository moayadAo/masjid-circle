import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
