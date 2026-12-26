import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_cubit.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_state.dart';
import 'package:masjid/feature/attendance/presentation/cubit/new_session_cubit.dart';
import 'package:masjid/feature/attendance/presentation/pages/attendance_session_page.dart';
import 'package:masjid/feature/attendance/widgets/add_session_bottom_sheet.dart';

import '../support/harness.dart';
import '../support/offline.dart';

const _today = '2026-12-24';

/// The newest session of the snapshot.
const _yesterday = 'server-2';

void main() {
  late FakePhone phone;
  AttendanceRepository repository() => getIt<AttendanceRepository>();

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
  });

  Future<AttendanceSessionModel> newSession() async {
    final result = await repository().start(circleId: 1, date: _today);
    return (result as SessionStarted).session;
  }

  Future<AttendanceDetailCubit> open(String localId) async {
    final cubit = AttendanceDetailCubit(
      repository: repository(),
      localId: localId,
    );
    await cubit.load();
    return cubit;
  }

  Map<int, String> marks(AttendanceSessionModel session) => {
    for (final r in session.records) r.studentId: r.status,
  };

  group('a new session', () {
    tearDown(() => phone.dispose());

    test('T7: is a draft until it is saved, then goes out whole', () async {
      final draft = await newSession();
      expect(draft.isDraft, isTrue);
      expect(marks(draft), {1: 'absent', 2: 'absent', 3: 'absent'});
      expect(phone.sent, isEmpty);

      final cubit = await open(draft.localId);
      await cubit.mark(1, 'present');
      await cubit.save();
      expect(cubit.state.step, AttendanceStep.saved);

      final ops = phone.sent.single;
      expect(ops.map((o) => o['type']), [
        'attendance.open',
        'attendance.records',
      ]);
      final opened = ops.first['payload'] as Map;
      expect(opened['client_uuid'], draft.localId);
      expect((opened['cycle_id'], opened['circle_id']), (2, 1));
      expect(opened['date'], _today);
      final records = ops.last['payload'] as Map;
      expect(records['session_client_uuid'], draft.localId);
      expect(records['records'], hasLength(3));
      await cubit.close();
    });

    test('T7: is kept without a connection and marked as waiting', () async {
      await phone.engine.refresh();
      phone.offline = true;
      final draft = await newSession();
      final cubit = await open(draft.localId);
      await cubit.save();
      expect(cubit.state.outcome, isA<SaveQueued>());
      final listed = (await repository().withUnsent([], 1)).single;
      expect((listed.date, listed.sync), (_today, SyncMark.waiting));

      phone.offline = false;
      await phone.engine.sync();
      expect(await repository().withUnsent([], 1), isEmpty);
      await cubit.close();
    });

    test('can be changed again after it was sent, from any list', () async {
      final cubit = await open((await newSession()).localId);
      await cubit.save();
      final id = (await repository().local(
        1,
      ))!.firstWhere((s) => s.date == _today).serverId;
      phone.connection.add(false);
      await pumpEventQueue();

      // The server's list calls it by number.
      final again = await open('server-$id');
      await again.mark(3, 'present');
      await again.save();
      expect(again.state.outcome, isA<SaveApplied>());
      final payload = phone.sent.last.single['payload'] as Map;
      expect(payload['session_id'], id);
      expect((await repository().local(1))!.where((s) => s.date == _today), [
        isA<AttendanceSessionModel>(),
      ]);
      await cubit.close();
      await again.close();
    });

    test('marks of a draft survive closing the app', () async {
      final draft = await newSession();
      final cubit = await open(draft.localId);
      await cubit.mark(2, 'late');
      await cubit.close();
      final again = await open(draft.localId);
      expect(marks(again.state.session!)[2], 'late');
      await again.close();
    });

    test('a draft can be given up; a saved session cannot', () async {
      final draft = await newSession();
      await repository().discardDraft(draft.localId);
      await repository().discardDraft(_yesterday);
      expect((await repository().local(1))!.map((s) => s.localId), [
        'server-2',
        'server-1',
      ]);
    });

    test('T9: a second one on the same day opens the first', () async {
      final draft = await newSession();
      final again = await repository().start(circleId: 1, date: _today);
      expect((again as SessionExists).session.localId, draft.localId);

      final old = await repository().start(circleId: 1, date: '2026-12-23');
      expect((old as SessionExists).session.localId, _yesterday);
    });

    test('says why it cannot start', () async {
      final unknown = await repository().start(circleId: 99, date: _today);
      expect((unknown as SessionNotStarted).failure.message, contains('طلاب'));
      await signIn(const AccessContext());
      final noCycle = await repository().start(circleId: 1, date: _today);
      expect((noCycle as SessionNotStarted).failure.message, contains('دورة'));
    });
  });

  test('a deleted student keeps a line, without a name', () {
    final record = AttendanceRecordModel.fromJson(const {
      'student_id': 7,
      'student': null,
      'status': 'absent',
    });
    expect(record.studentName, 'طالب محذوف');
  });

  group('a saved session', () {
    setUp(() async {
      await phone.engine.refresh();
      // Opened from the copy on the phone, as without a connection.
      phone.connection.add(false);
      await pumpEventQueue();
    });
    tearDown(() => phone.dispose());

    test('sends only the changed marks, and what they started from', () async {
      final cubit = await open(_yesterday);
      expect(cubit.hasUnsavedChanges, isFalse);
      await cubit.mark(1, 'excused');
      expect(cubit.hasUnsavedChanges, isTrue);
      await cubit.save();

      final op = phone.sent.single.single;
      expect(op['type'], 'attendance.records');
      final payload = op['payload'] as Map;
      expect(payload['session_id'], 2);
      expect(payload['records'], [
        {
          'student_id': 1,
          'status': 'excused',
          'note': null,
          'base_updated_at': '2026-12-24T14:00:00+00:00',
        },
      ]);
      await cubit.close();
    });

    test('nothing changed: nothing is sent', () async {
      final cubit = await open(_yesterday);
      await cubit.save();
      expect(cubit.state.step, AttendanceStep.saved);
      expect(phone.sent, isEmpty);
      await cubit.close();
    });

    test('a refusal keeps the marks on screen and restores the copy', () async {
      phone.answer = (request) async => FakePhone.syncAnswer([
        {
          'op_id':
              (((request.data as Map)['ops'] as List).single as Map)['op_id'],
          'status': 'rejected',
          'reason': 'session_locked',
          'message': 'الجلسة مقفلة',
        },
      ]);
      final cubit = await open(_yesterday);
      await cubit.mark(1, 'excused');
      await cubit.save();
      expect(cubit.state.step, AttendanceStep.ready);
      expect(marks(cubit.state.session!)[1], 'excused');
      expect(cubit.state.outcome?.refusalMessage, 'الجلسة مقفلة');
      expect(await phone.ops(), isEmpty);

      final again = await open(_yesterday);
      expect(marks(again.state.session!)[1], 'present');
      await cubit.close();
      await again.close();
    });

    test('cannot be changed while a conflict is open', () async {
      phone.answer = _conflict;
      final cubit = await open(_yesterday);
      await cubit.mark(1, 'excused');
      await cubit.save();
      expect(cubit.state.outcome, isA<SaveConflicted>());

      final again = await open(_yesterday);
      expect(again.state.session!.sync, SyncMark.conflict);
      await again.mark(1, 'late');
      expect(marks(again.state.session!)[1], 'excused');
      await cubit.close();
      await again.close();
    });
  });

  group('screens', () {
    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10)); // toast and patience
      await during(tester, phone.dispose);
      await tester.pump();
    }

    Future<void> openPage(WidgetTester tester) async {
      await during(tester, phone.engine.refresh);
      phone.connection.add(false);
      await settle(tester);
      await pumpScreen(
        tester,
        const AttendanceSessionPage(localId: _yesterday),
      );
      await settle(tester);
    }

    testWidgets('a mark changes with a tap', (tester) async {
      final semantics = tester.ensureSemantics();
      await openPage(tester);
      final excused = find.bySemanticsLabel('أنس الخطيب، غياب مبرر');
      expect(tester.getSemantics(excused), isSemantics(isSelected: false));
      await tester.tap(excused);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(excused), isSemantics(isSelected: true));
      expect(find.text('حفظ الحضور'), findsOneWidget);
      semantics.dispose();
      await stop(tester);
    });

    testWidgets('who may only look finds no save button', (tester) async {
      await signIn(
        const AccessContext(
          abilities: {'can_view_attendance': true},
          features: {'mobile_attendance': true},
          cycleId: 2,
        ),
      );
      await openPage(tester);
      expect(find.text('أنس الخطيب'), findsOneWidget);
      expect(find.text('حفظ الحضور'), findsNothing);
      await stop(tester);
    });

    testWidgets('the sheet offers the session the day already has', (
      tester,
    ) async {
      await during(
        tester,
        () => repository().start(
          circleId: 1,
          date: isoDate(phone.engine.now().toLocal()),
        ),
      );
      Object? chosen;
      await pumpScreen(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await showModalBottomSheet<Object>(
              context: context,
              isScrollControlled: true,
              builder: (_) => BlocProvider(
                create: (_) => NewSessionCubit(repository: repository()),
                child: const AddSessionBottomSheet(circleId: 1),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('بدء التسجيل'));
      await settle(tester);
      expect(find.text('توجد جلسة لهذا اليوم في هذه الحلقة.'), findsOneWidget);
      await tester.tap(find.text('فتح الجلسة الموجودة'));
      await tester.pumpAndSettle();
      expect(chosen, isA<AttendanceSessionModel>());
      await stop(tester);
    });
  });
}

final _conflict = FakePhone.conflictOn(
  student: 1,
  server: 'late',
  client: 'excused',
);
