import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/period/report_period.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/data/child.dart';
import 'package:masjid_parents/feature/children/data/child_records.dart';
import 'package:masjid_parents/feature/children/data/child_summary.dart';
import 'package:masjid_parents/feature/children/data/children_repository.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/shared/day_label.dart';

import 'support/app.dart';

Recitation _recited(String date, num pages) =>
    Recitation(date: date, range: '', pages: pages, rating: 'good', points: 0);

void main() {
  group('reads the server\'s answers', () {
    test('children', () {
      final child = Child.listFrom(fixture('children')['data']).single;
      expect(child.name, 'أنس الخطيب');
      expect(child.circle, 'حلقة النور');
      expect(child.teacher, 'الأستاذ أحمد');
      expect((child.points, child.attendanceRate), (180, 50));
      expect(Child.listFrom(fixture('children_none')['data']), isEmpty);
    });

    test('a child without a circle, with fractions', () {
      final child = Child.fromJson(const {
        'id': 3,
        'name': 'x',
        'status': 'inactive',
        'circle': null,
        'cycle': null,
        'points_total': 12.0,
        'attendance_rate_30d': 66.67,
      });
      expect((child.circle, child.points), (null, 12));
      expect(child.attendanceRate, 66.67);
    });

    test('the summary', () async {
      ParentPhone();
      final result = await getIt<ChildrenRepository>().summary(
        1,
        ReportPeriod.of(PeriodPreset.month, today),
      );
      final summary = result.getOrElse(() => throw StateError('refused'));
      expect((summary.points, summary.rank, summary.pages), (180, 1, 5));
      expect(summary.pointsBySource.keys, [
        'attendance',
        'recitation',
        'juz_exam',
        'manual_adjustment',
      ]);
      expect(summary.lastRecitation, '2026-12-24');
    });

    test('a summary of nothing', () {
      final summary = ChildSummary.fromJson(const {
        'points': {'total': 0, 'rank_in_circle': null, 'by_source': <Object>[]},
        'recitations': {'total_pages': 2.5},
        'latest_recitation_date': null,
      });
      expect(summary.hasAttendance, isFalse);
      expect((summary.rank, summary.pages), (null, 2.5));
    });

    test('changes of the points, without saying the day twice', () {
      final entries = [
        for (final row in fixture('points')['data'] as List)
          PointEntry.fromJson(row as Map<String, dynamic>),
      ];
      expect(
        (entries.last.source, entries.last.description),
        ('الحضور', 'حاضر'),
      );
      expect(entries[1].description, 'اختبار الجزء 30 · جيد جداً');
      expect(entries.first.description, isNull);
    });

    test('exams of the mosque and of the Awqaf', () {
      final row = (fixture('exams')['data'] as List).first;
      final exam = Exam.fromJson(row as Map<String, dynamic>);
      expect((exam.range, exam.rating), ('الجزء 30', 'very_good'));
      final awqaf = Exam.fromJson(const {
        'exam_type': 'awqaf',
        'score': 92.0,
        'max_score': 100,
        'passed': true,
        'points_awarded': 40.0,
      });
      expect((awqaf.isAwqaf, awqaf.points, awqaf.passed), (true, 40, true));
      expect(awqaf.score, contains('92 / 100'));
    });
  });

  test('pages of a day are counted only when the whole day is here', () {
    final items = [
      _recited('2026-12-24', 2),
      _recited('2026-12-24', 1.5),
      _recited('2026-12-23', 3),
    ];
    List<num?> pages({required bool hasMore}) => [
      for (final day in RecitationDay.of(items, hasMore: hasMore)) day.pages,
    ];
    expect(pages(hasMore: false), [3.5, 3]);
    expect(pages(hasMore: true), [3.5, null]);
    expect(RecitationDay.of(const [], hasMore: false), isEmpty);
  });

  test('days are said as people say them', () {
    expect(dayLabel('2026-12-25', today), 'اليوم');
    expect(dayLabel('2026-12-24', today), 'أمس');
    expect(dayLabel('2026-12-22', today), 'الثلاثاء \u206622/12\u2069');
    expect(dayLabel('2025-12-22', today), contains('22/12/2025'));
    expect(dayLabel('?', today), '?');
  });

  test('a child that is gone makes the list load again', () async {
    final phone = ParentPhone(
      answer: except('/summary', (_) async => refused(404, 'not_found')),
    );
    await phone.signIn();
    final cubit = getIt<ChildrenCubit>();
    await cubit.load();
    phone.server.answer = (_) async => ok('children_none');
    final lost = getIt<ChildrenRepository>().lost.first;
    phone.server.answer = (request) async => request.path.endsWith('/summary')
        ? refused(404, 'not_found')
        : ok('children_none');
    await getIt<ChildrenRepository>().summary(
      1,
      ReportPeriod.of(PeriodPreset.cycle, today),
    );
    expect(await lost, 1);
    await cubit.stream.firstWhere((state) => state.data?.isEmpty ?? false);
  });

  group('on screen', () {
    testWidgets('every part of the child\'s page', (tester) async {
      final phone = ParentPhone();
      await phone.signIn();
      await openApp(tester);
      expect(find.text('180'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      await press(tester, 'أنس الخطيب');
      final asked = phone.server.requests.last;
      expect(asked.queryParameters, {'from': '2026-12-01', 'to': '2026-12-25'});
      expect(find.text('5 صفحات'), findsOneWidget);
      expect(find.text('حاضر: 1'), findsOneWidget);

      await press(tester, 'الدورة');
      expect(phone.server.requests.last.queryParameters, isEmpty);

      await tester.tap(find.widgetWithText(Tab, 'الحضور'));
      await settle(tester);
      expect(find.text('غائب'), findsOneWidget);

      await tester.tap(find.widgetWithText(Tab, 'التسميع'));
      await settle(tester);
      expect(find.text('صفحات 4 – 5'), findsOneWidget);
      expect(find.text('أمس'), findsOneWidget);

      await tester.tap(find.widgetWithText(Tab, 'الاختبارات'));
      await settle(tester);
      expect(find.text('الجزء 30'), findsOneWidget);

      await tester.tap(find.widgetWithText(Tab, 'النقاط'));
      await settle(tester);
      expect(find.text('180'), findsOneWidget);
      expect(find.text('+75'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a tab is not asked for before it is opened', (tester) async {
      final phone = ParentPhone();
      await phone.signIn();
      await openApp(tester);
      await press(tester, 'أنس الخطيب');
      expect(phone.paths.where((p) => p.endsWith('/juz-exams')), isEmpty);
      await closeApp(tester);
    });

    testWidgets('no lessons yet is not shown as 0%', (tester) async {
      final children = fixture('children');
      ((children['data'] as List).first as Map)['attendance_rate_30d'] = 0;
      final phone = ParentPhone(
        answer: except(
          '/children',
          (_) async => FakeServer.json(200, children),
        ),
      );
      await phone.signIn();
      await openApp(tester);
      expect(find.text('لا حضور مسجّل'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a child that was unlinked meanwhile', (tester) async {
      final phone = ParentPhone();
      await phone.signIn();
      await openApp(tester);
      phone.server.answer = (request) async => switch (request.path) {
        final p when p.endsWith('/children') => ok('children_none'),
        final p when p.contains('/children/') => refused(404, 'not_found'),
        _ => await recorded(request),
      };
      await press(tester, 'أنس الخطيب');
      expect(find.text('لم يعد لديك وصول لهذا الطالب'), findsOneWidget);
      expect(find.textContaining('لا أبناء مرتبطين'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('without a connection it can be tried again', (tester) async {
      final phone = ParentPhone(answer: offline);
      await phone.signIn();
      await openApp(tester);
      expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
      phone.server.answer = recorded;
      await press(tester, 'إعادة المحاولة');
      expect(find.text('أنس الخطيب'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a card adds one more child', (tester) async {
      final phone = ParentPhone();
      await phone.signIn();
      await openApp(tester);
      await press(tester, 'إضافة ابن');
      await type(tester, 'أو اكتب الرمز', 'WXYZ6789');
      await press(tester, 'الأم');
      await press(tester, 'إضافة');
      expect(phone.server.requests.last.data, {
        'code': 'WXYZ6789',
        'relationship': 'mother',
      });
      expect(find.text('عمر الحلبي'), findsOneWidget);
      await closeApp(tester);
    });
  });
}
