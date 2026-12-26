import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/sync_center/data/sync_center_repository.dart';
import 'package:masjid/feature/sync_center/presentation/pages/sync_center_page.dart';
import 'package:masjid/shared/quran/page_range.dart';

import '../support/harness.dart';
import '../support/offline.dart';

void main() {
  late FakePhone phone;
  SyncCenterRepository center() => getIt<SyncCenterRepository>();

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
  });

  /// A recitation the server refused after its form was closed.
  Future<void> refusedRecitation() async {
    phone.offline = true;
    await getIt<RecitationsRepository>().create(
      RecitationInput(
        cycleId: 2,
        circleId: 1,
        studentId: 1,
        part: RecitedPages(PageRange(6, 7)),
        rating: 'good',
        recitedAt: '2026-12-24',
      ),
      clientUuid: 'refused-1',
      studentName: 'أنس الخطيب',
    );
    phone
      ..offline = false
      ..answer = (request) async => FakePhone.replay(request, 'sync_overlap');
    await phone.engine.sync();
  }

  /// Both the teacher and the management changed the mark of student 1.
  Future<void> disputedMark() async {
    await phone.engine.refresh();
    phone.connection.add(false);
    await Future<void>.delayed(Duration.zero);
    final attendance = getIt<AttendanceRepository>();
    final original = (await attendance.session(
      'server-2',
    )).getOrElse(() => fail('no session'));
    phone.answer = FakePhone.conflictOn(
      student: 1,
      server: 'late',
      client: 'excused',
    );
    final outcome = await attendance.save(
      original.copyWith(
        records: [
          for (final r in original.records)
            r.studentId == 1 ? r.withStatus('excused') : r,
        ],
      ),
      original,
    );
    expectSync(outcome, isA<SaveConflicted>());
    phone.answer = FakePhone.applyAll;
  }

  Future<String> markOfAnas() async {
    final rows = await phone.db.select(phone.db.attendanceRecords).get();
    return rows
        .singleWhere((r) => r.sessionId == 'server-2' && r.studentId == 1)
        .status;
  }

  group('decisions', () {
    tearDown(() => phone.dispose());

    test('my value is sent again, for the disputed student only', () async {
      await disputedMark();
      await center().keepMine((await phone.ops()).single);
      final records =
          (phone.sent.last.single['payload'] as Map)['records'] as List;
      expect(records.single, containsPair('force', true));
      expect(records.single, containsPair('student_id', 1));
      expect((await phone.ops()).single.state, OpState.applied);
      expect(await markOfAnas(), 'excused');
    });

    test('the server\'s value is taken over without sending', () async {
      await disputedMark();
      final before = phone.sent.length;
      await center().keepServer((await phone.ops()).single);
      expect(await phone.ops(), isEmpty);
      expect(phone.sent, hasLength(before));
      expect(await markOfAnas(), 'late');
    });

    test('a refused save can be tried again', () async {
      await refusedRecitation();
      phone.answer = FakePhone.applyAll;
      await center().retry((await phone.ops()).single);
      expect((await phone.ops()).single.state, OpState.applied);
    });
  });

  group('screen', () {
    Future<void> open(WidgetTester tester) async {
      await pumpScreen(tester, const SyncCenterPage());
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    testWidgets('T13: a refused save says why, and deleting it removes it', (
      tester,
    ) async {
      await during(tester, refusedRecitation);
      await open(tester);
      expect(find.text('أنس الخطيب، حلقة النور'), findsNothing);
      expect(find.textContaining('أنس الخطيب'), findsOneWidget);
      expect(find.textContaining('تم تسجيله مسبقا'), findsOneWidget);
      expect(find.text('تعديل'), findsOneWidget);

      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف').last);
      await settle(tester);
      expect(find.text('لا توجد عمليات فاشلة.'), findsOneWidget);
      expect(await during(tester, phone.ops), isEmpty);
      final kept = await during(
        tester,
        phone.db.select(phone.db.recitations).get,
      );
      expect(kept.where((r) => r.serverId == null), isEmpty);
      await stop(tester);
    });

    testWidgets('a conflict shows both values and takes the choice', (
      tester,
    ) async {
      await during(tester, disputedMark);
      await open(tester);
      expect(find.text('أنس الخطيب'), findsWidgets);
      expect(find.text('غياب مبرر'), findsOneWidget);
      expect(find.text('متأخر'), findsOneWidget);
      await tester.tap(find.text('اعتماد قيمة الخادم'));
      await settle(tester);
      expect(find.text('لا توجد تعارضات.'), findsOneWidget);
      expect(await during(tester, markOfAnas), 'late');
      await stop(tester);
    });

    testWidgets('an empty queue is said so', (tester) async {
      await open(tester);
      expect(find.text('لا شيء بانتظار الإرسال.'), findsOneWidget);
      await stop(tester);
    });
  });
}
