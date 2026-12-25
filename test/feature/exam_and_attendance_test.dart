import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/attendance/data_source/model/attendance_models.dart';
import 'package:masjid/feature/attendance/data_source/remote/attendance_service.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_cubit.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_state.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_sessions_cubit.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_sessions_state.dart';
import 'package:masjid/feature/attendance/presentation/pages/attendance_session_page.dart';
import 'package:masjid/feature/attendance/widgets/add_session_bottom_sheet.dart';
import 'package:masjid/feature/examiner/data/models/juz_exam_model.dart';
import 'package:masjid/feature/examiner/data_source/remote/examiner_service.dart';
import 'package:masjid/feature/examiner/presentation/cubit/juz_exam_form_cubit.dart';
import 'package:masjid/feature/examiner/presentation/cubit/juz_exam_form_state.dart';

import '../support/harness.dart';

AttendanceSessionModel _session() => AttendanceSessionModel.fromJson(
  fixture('session_opened')['data'] as Map<String, dynamic>,
);

void main() {
  setUp(() async {
    useFakeSession();
    await signIn(examinerAccess);
  });

  group('juz exam form', () {
    JuzExamFormCubit filled(ExaminerService service) =>
        JuzExamFormCubit(examinerService: service)
          ..selectJuz(29)
          ..selectRating(JuzExamRating.excellent);

    test('sends the active cycle and one key per save', () async {
      var calls = 0;
      final net = fakeApi((_) async {
        calls++;
        return calls == 1
            ? FakeServer.error(500, 'x')
            : FakeServer.json(201, fixture('juz_exam_created'));
      });
      final cubit = filled(ExaminerServiceImpl(apiConsumer: net.api));
      await cubit.submit(studentId: 1, circleId: 1);
      expect(cubit.state, isA<JuzExamFormFailureState>());
      expect(cubit.juzNumber, 29);
      await cubit.submit(studentId: 1, circleId: 1);
      expect(cubit.state, isA<JuzExamFormSuccessState>());

      final [first, second] = net.server.requests;
      expect(first.data['cycle_id'], 2);
      expect(first.data['client_uuid'], isNotEmpty);
      expect(second.data, first.data);
      expect(
        second.headers['Idempotency-Key'],
        first.headers['Idempotency-Key'],
      );
      await cubit.close();
    });

    test('server errors stay by field until edited', () async {
      final net = fakeApi(
        (_) async => FakeServer.error(
          422,
          'م',
          data: {
            'notes': ['الملاحظات مطلوبة'],
          },
        ),
      );
      final cubit = filled(ExaminerServiceImpl(apiConsumer: net.api));
      await cubit.submit(studentId: 1, circleId: 1);
      expect(cubit.fieldErrors, {'notes': 'الملاحظات مطلوبة'});
      cubit.updateNotes('أعد');
      expect(cubit.fieldErrors, isEmpty);
      await cubit.close();
    });

    test('nothing is sent without a cycle, a circle or a note', () async {
      final net = fakeApi((_) async => FakeServer.json(201, {}));
      final cubit = filled(ExaminerServiceImpl(apiConsumer: net.api));

      await cubit.submit(studentId: 1, circleId: null);
      expect(cubit.state, isA<JuzExamFormValidationState>());

      cubit.selectRating(JuzExamRating.failed);
      await cubit.submit(studentId: 1, circleId: 1);
      expect(cubit.fieldErrors.keys, ['notes']);

      await UserSession.setAccess(
        const AccessContext(features: {'mobile_examiner': true}),
      );
      await cubit.submit(studentId: 1, circleId: 1);
      expect(cubit.state, isA<JuzExamFormValidationState>());
      expect(net.server.requests, isEmpty);
      await cubit.close();
    });

    test('the answer to a form already left is ignored', () async {
      final net = fakeApi((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return FakeServer.json(201, fixture('juz_exam_created'));
      });
      final cubit = filled(ExaminerServiceImpl(apiConsumer: net.api));
      final saving = cubit.submit(studentId: 1, circleId: 1);
      cubit.resetForm();
      await saving;
      expect(cubit.state, isA<JuzExamFormInitialState>());
      await cubit.close();
    });
  });

  group('attendance', () {
    test('a failed save keeps the marks and reuses the key', () async {
      var calls = 0;
      final net = fakeApi((_) async {
        calls++;
        return calls == 1
            ? FakeServer.error(500, 'x')
            : FakeServer.json(200, fixture('session_opened'));
      });
      final cubit = AttendanceDetailCubit(
        attendanceService: AttendanceServiceImpl(apiConsumer: net.api),
      )..loadFromSession(_session());
      final student = cubit.session!.records.first.studentId;
      cubit.changeRecordStatus(studentId: student, newStatus: 'late');

      await cubit.submitAllRecords();
      expect(cubit.state, isA<SubmitRecordsFailureState>());
      expect(cubit.session!.records.first.status, 'late');
      await cubit.submitAllRecords();
      expect(cubit.state, isA<SubmitRecordsSuccessState>());

      final [first, second] = net.server.requests;
      expect(
        second.headers['Idempotency-Key'],
        first.headers['Idempotency-Key'],
      );
      await cubit.close();
    });

    testWidgets('a day already open: error under the date, and a way in', (
      tester,
    ) async {
      final existing = _session();
      final today = DateTime.now();
      final date =
          '${today.year}-${'${today.month}'.padLeft(2, '0')}-'
          '${'${today.day}'.padLeft(2, '0')}';
      final session = fixture('session_opened')['data'] as Map;
      session['date'] = date;

      final net = fakeApi((request) async {
        if (request.method == 'GET') {
          return FakeServer.json(200, {
            'data': [session],
            'meta': {
              'pagination': {
                'current_page': 1,
                'per_page': 15,
                'total': 1,
                'last_page': 1,
                'pages_count': 1,
                'has_next_page': false,
              },
            },
          });
        }
        return FakeServer.error(
          409,
          'الجلسة موجودة',
          code: 'attendance_session_exists',
          data: {
            'date': ['الجلسة موجودة'],
          },
        );
      });
      final cubit = AttendanceSessionsCubit(
        attendanceService: AttendanceServiceImpl(apiConsumer: net.api),
      );
      await tester.runAsync(() => cubit.loadSessions(circleId: 1));
      expect(cubit.state, isA<AttendanceSessionsSuccessState>());

      AttendanceSessionModel? result;
      await pumpScreen(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showModalBottomSheet<AttendanceSessionModel>(
                context: context,
                isScrollControlled: true,
                builder: (_) => BlocProvider.value(
                  value: cubit,
                  child: const AddSessionBottomSheet(circleId: 1),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إنشاء الجلسة'));
      await settle(tester);
      expect(find.text('الجلسة موجودة'), findsOneWidget);

      await tester.tap(find.text('فتح الجلسة الموجودة'));
      await tester.pumpAndSettle();
      expect(result?.id, existing.id);
      await tester.runAsync(cubit.close);
    });

    testWidgets('without the permission the list is read-only', (tester) async {
      await tester.runAsync(
        () => UserSession.setAccess(
          const AccessContext(abilities: {'can_view_attendance': true}),
        ),
      );
      final cubit = AttendanceDetailCubit(
        attendanceService: AttendanceServiceImpl(
          apiConsumer: fakeApi((_) async => FakeServer.json(200, {})).api,
        ),
      );
      await pumpScreen(
        tester,
        BlocProvider.value(
          value: cubit,
          child: AttendanceSessionPage(
            sessionId: 1,
            preloadedSession: _session(),
          ),
        ),
      );
      expect(find.text('حفظ سجل الحضور'), findsNothing);
      await tester.runAsync(() => UserSession.setAccess(teacherAccess));
      await tester.pump();
      expect(find.text('حفظ سجل الحضور'), findsOneWidget);
      await tester.runAsync(cubit.close);
    });
  });

  test('failures are shown to the user as text, never as a type', () {
    expect('${const OfflineFailure()}', 'لا يوجد اتصال بالإنترنت');
  });
}
