import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/presentation/pages/student_report_page.dart';
import 'package:masjid/feature/circle_reports/widgets/circle_report_sheet.dart';
import 'package:masjid/feature/circle_reports/widgets/circle_reports_tab.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/period/report_period.dart';

import '../support/harness.dart';
import '../support/offline.dart';

final _access = AccessContext(
  abilities: teacherAccess.abilities,
  features: teacherAccess.features,
  permissions: const ['index circle reports'],
  circlesCount: 1,
  cycleId: 2,
);

Json _data(String name) => fixture(name)['data'] as Json;

void main() {
  group('periods', () {
    (String?, String?) days(PeriodPreset preset, DateTime today) {
      final period = ReportPeriod.of(preset, today);
      return (period.from, period.to);
    }

    test('T2: the week starts on Saturday', () {
      // 2026-12-19 is a Saturday.
      for (final (today, start) in [
        (DateTime(2026, 12, 19), '2026-12-19'),
        (DateTime(2026, 12, 20), '2026-12-19'),
        (DateTime(2026, 12, 25, 23, 59), '2026-12-19'),
        (DateTime(2027), '2026-12-26'),
      ]) {
        expect(days(PeriodPreset.week, today).$1, start);
      }
    });

    test('the cycle is left to the server, the rest ends today', () {
      final today = DateTime(2026, 12, 25);
      expect(days(PeriodPreset.today, today), ('2026-12-25', '2026-12-25'));
      expect(days(PeriodPreset.month, today), ('2026-12-01', '2026-12-25'));
      expect(ReportPeriod.of(PeriodPreset.cycle, today).toQuery(), isEmpty);
      expect(const ReportPeriod.custom(null, '2026-12-05').toQuery(), {
        'to': '2026-12-05',
      });
    });
  });

  group('what the server says', () {
    test('T1: a whole report', () {
      final report = CircleReport.fromJson(_data('circle_report'));
      expect(report.circleName, 'حلقة النور');
      expect(report.attendance.rateLabel, ltr('50%'));
      expect(report.pagesByRating, {
        'excellent': 3,
        'very_good': 2,
        'good': 2,
        'failed': 0,
      });
      expect(report.withoutRecitation, 1);
      // Someone who left is listed, and not counted among them.
      expect(report.students, hasLength(4));
      expect(report.students.where((s) => s.didNotRecite), hasLength(1));
      expect(report.isEmpty, isFalse);

      final student = StudentReport.fromJson(_data('student_report'));
      expect(student.points, 180);
      expect(student.lastSessions.first.result, 'present');
      expect(student.exams.single.what, 'الجزء 30');
    });

    test('T1: a report with nothing in it', () {
      final report = CircleReport.fromJson(const {});
      expect(report.isEmpty, isTrue);
      // No attendance taken is not the same as nobody came.
      expect(report.attendance.rateLabel, '—');
      expect(StudentReport.fromJson(const {}).points, 0);
    });

    test('T5: students by points, attendance or pages', () {
      StudentRow row(int id, int points, num pages, [int? rate]) =>
          StudentRow.fromJson({
            'id': id,
            'points': points,
            'pages': pages,
            'present': rate == null ? 0 : 1,
            'attendance_rate': rate ?? 0,
          });
      final rows = [
        row(1, 9, 0.5),
        row(2, 9, 2, 0),
        row(3, 1, 1.5, 80),
        row(4, 20, 0, 80),
      ];
      List<int> by(StudentOrder order) => [
        for (final row in order.sort(rows)) row.id,
      ];
      expect(by(StudentOrder.points), [4, 1, 2, 3]);
      expect(by(StudentOrder.attendance), [3, 4, 2, 1]);
      expect(by(StudentOrder.pages), [2, 3, 1, 4]);
    });
  });

  test('T4: reports need their permission', () {
    expect(CircleTab.visibleFor(_access), contains(CircleTab.reports));
    expect(
      CircleTab.visibleFor(teacherAccess),
      isNot(contains(CircleTab.reports)),
    );
    expect(RouteAccess.allows(Routes.studentReport, teacherAccess), isFalse);
    expect(RouteAccess.allows(Routes.studentReport, _access), isTrue);
  });

  group('screens', () {
    late FakePhone phone;
    late ResponseBody Function(RequestOptions request) reports;

    setUp(() async {
      await getIt.reset();
      useFakeSession();
      await signIn(_access);
      phone = FakePhone()..install();
      reports = (request) => FakeServer.json(
        200,
        fixture(
          request.path.contains('/students/')
              ? 'student_report'
              : 'circle_report',
        ),
      );
      phone.answer = (request) async => request.path.endsWith('/summary')
          ? reports(request)
          : FakePhone.applyAll(request);
    });

    List<Map<String, dynamic>> asked() => [
      for (final request in phone.net.server.requests)
        if (request.path.endsWith('/summary')) request.queryParameters,
    ];

    Future<void> show(WidgetTester tester, Widget screen) async {
      await pumpScreen(tester, screen);
      await settle(tester);
    }

    Future<void> tap(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pump();
      await tester.tap(find.text(text));
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    const student = StudentReportPage(
      circleId: 1,
      studentId: 1,
      args: StudentReportArgs(
        name: 'أنس الخطيب',
        period: ReportPeriod.custom('2026-12-01', '2026-12-24'),
      ),
    );

    testWidgets('another period is asked for, without its old numbers', (
      tester,
    ) async {
      await show(tester, const CircleReportsTab(circleId: 1));
      expect(asked().single['from'], endsWith('-01'));
      expect(find.text('213'), findsOneWidget);

      reports = (_) => FakeServer.json(200, {'data': <String, Object>{}});
      await tap(tester, 'الدورة');
      expect(asked().last, isEmpty);
      expect(find.text('213'), findsNothing);
      expect(find.text('لا توجد بيانات في هذه الفترة'), findsOneWidget);
      expect(find.text('مشاركة'), findsNothing);
      await stop(tester);
    });

    testWidgets('one tap leaves those who did not recite', (tester) async {
      await show(tester, const CircleReportsTab(circleId: 1));
      await tap(tester, 'دون تسميع: 1');
      expect(find.text('زيد المصري'), findsOneWidget);
      expect(find.text('أنس الخطيب'), findsNothing);
      // Left the circle, so nobody waits for them.
      expect(find.text('طارق العلي'), findsNothing);
      await stop(tester);
    });

    testWidgets('T3: a refused circle is explained, without a retry', (
      tester,
    ) async {
      reports = (_) => FakeServer.error(
        403,
        'لا تملك صلاحية على هذه الحلقة',
        code: 'circle_access_denied',
      );
      await show(tester, const CircleReportsTab(circleId: 1));
      expect(find.text('لا تملك صلاحية على هذه الحلقة'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsNothing);
      await stop(tester);
    });

    testWidgets('without a connection it can be asked for again', (
      tester,
    ) async {
      phone.offline = true;
      await show(tester, const CircleReportsTab(circleId: 1));
      phone.offline = false;
      await tap(tester, 'إعادة المحاولة');
      expect(find.text('213'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('a student\'s report is about the same days', (tester) async {
      await show(tester, student);
      expect(asked().single, {'from': '2026-12-01', 'to': '2026-12-24'});
      expect(find.text('180'), findsOneWidget);
      expect(find.text('حاضر: 1'), findsOneWidget);
      expect(find.text('غائب: 1'), findsOneWidget);
      expect(find.text('من الإدارة'), findsOneWidget);
      // Sources that gave nothing are left out.
      expect(find.text('مكافآت الأستاذ'), findsNothing);
      await tester.scrollUntilVisible(find.text('اختبار جزء، الجزء 30'), 200);
      await stop(tester);
    });

    testWidgets('the bar shows each rating by its share', (tester) async {
      await pumpScreen(
        tester,
        const PagesByRating(
          pages: {'excellent': 1.5, 'good': 0.5, 'failed': 0},
        ),
      );
      final parts = tester
          .renderObjectList<RenderBox>(
            find.descendant(
              of: find.byType(ClipRRect),
              matching: find.byType(ColoredBox),
            ),
          )
          .map((box) => box.size)
          .toList();
      expect(parts, hasLength(2));
      expect(parts.first.height, 8);
      expect(parts.first.width, closeTo(parts.last.width * 3, 0.1));
      await stop(tester);
    });

    testWidgets('the page that is sent holds every number', (tester) async {
      final report = CircleReport.fromJson(_data('circle_report'));
      await pumpScreen(
        tester,
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: CircleReportSheet(
              report: report,
              students: report.students,
              page: 1,
              pages: 2,
            ),
          ),
        ),
      );
      expect(
        find.text('من ${ltr('2026-12-01')} إلى ${ltr('2026-12-24')}'),
        findsOneWidget,
      );
      expect(find.text('طارق العلي'), findsOneWidget);
      expect(find.text('صفحة 1 من 2'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('everything fits a small phone with large text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final screen in const [CircleReportsTab(circleId: 1), student]) {
        await show(tester, screen);
        tester.view.physicalSize = const Size(320, 640);
        await settle(tester);
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await settle(tester);
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: '$screen');
        await tester.pumpWidget(const SizedBox());
      }
      await stop(tester);
    });
  });
}
