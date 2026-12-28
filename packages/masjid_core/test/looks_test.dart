import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/format/day_label.dart';
import 'package:masjid_core/ui/attendance_bar.dart';
import 'package:masjid_core/ui/attendance_style.dart';
import 'package:masjid_core/ui/page_mark.dart';
import 'package:masjid_core/widgets/app_group.dart';

void main() {
  test('a day is said the way people say it', () {
    final now = DateTime(2026, 3, 1, 9);
    expect(dayLabel('2026-03-01', now), 'اليوم');
    expect(dayLabel('2026-02-28', now), 'أمس');
    expect(dayLabel('2026-02-25', now), 'الأربعاء ${ltr('25/2')}');
    expect(dayLabel('2025-12-31', now), 'الأربعاء ${ltr('31/12/2025')}');
    expect(dayLabel('soon', now), 'soon');
    expect(writtenDate('2014-03-20'), '20 آذار 2014');
    expect(writtenDate(''), '');
  });

  test('the pages come out of the label of the server', () {
    (int?, int?) pages(String label) {
      final mark = PageMark.ofLabel(label);
      return (mark.from, mark.to);
    }

    expect(pages('4 – 5'), (4, 5));
    expect(pages('582'), (582, 582));
    expect(pages('الفاتحة'), (null, null));
  });

  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    ScreenUtilBootstrap.init(
      builder: (_, _) => MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: child),
      ),
    ),
  );

  testWidgets('the bar leaves out what never happened', (tester) async {
    const counts = {AttendanceStyle.present: 3, AttendanceStyle.absent: 1};
    await show(tester, const AttendanceBar(counts: counts));
    expect(find.text('حاضر: 3'), findsOneWidget);
    expect(find.text('بعذر: 0'), findsNothing);
    await show(tester, const AttendanceBar(counts: counts, showZeros: true));
    expect(find.text('بعذر: 0'), findsOneWidget);
  });

  testWidgets('a group draws a line between rows, and an arrow on what opens', (
    tester,
  ) async {
    var opened = 0;
    await show(
      tester,
      AppGroup(
        children: [
          const AppRow(title: 'one'),
          const AppRow(title: 'two', lines: ['more']),
          AppRow(title: 'three', onTap: () => opened++),
        ],
      ),
    );
    expect(find.byType(GroupLine), findsNWidgets(2));
    expect(find.byType(OpensMark), findsOneWidget);
    await tester.tap(find.text('three'));
    expect(opened, 1);
  });
}
