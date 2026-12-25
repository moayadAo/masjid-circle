import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/examiner/data/juz_exams_repository.dart';
import 'package:masjid/feature/examiner/data/models/juz_exam_model.dart';
import 'package:masjid/feature/examiner/presentation/cubit/juz_exam_form_cubit.dart';
import 'package:masjid/feature/examiner/presentation/cubit/juz_exam_form_state.dart';

import '../support/harness.dart';
import '../support/offline.dart';

void main() {
  late FakePhone phone;
  late JuzExamFormCubit cubit;

  setUp(() async {
    useFakeSession();
    await signIn(examinerAccess);
    phone = FakePhone();
    cubit =
        JuzExamFormCubit(repository: JuzExamsRepository(engine: phone.engine))
          ..selectJuz(29)
          ..selectRating(JuzExamRating.excellent);
  });
  tearDown(() async {
    await cubit.close();
    await phone.dispose();
  });

  Future<void> submit({int? circleId = 1}) =>
      cubit.submit(studentId: 1, circleId: circleId, studentName: 'أنس');

  test('is sent with the active cycle', () async {
    await submit();
    final state = cubit.state as JuzExamFormSuccessState;
    expect(state.outcome, isA<SaveApplied>());
    final payload = phone.sent.single.single['payload'] as Map;
    expect(payload['cycle_id'], 2);
    expect(payload['juz_number'], 29);
    expect(payload['client_uuid'], isNotEmpty);
  });

  test('waits on the phone without a connection', () async {
    phone.offline = true;
    await submit();
    expect((cubit.state as JuzExamFormSuccessState).outcome, isA<SaveQueued>());
    expect((await phone.ops()).single.studentName, 'أنس');
  });

  test('server errors stay by field until edited; a retry adds none', () async {
    phone.answer = (request) async => FakePhone.syncAnswer([
      {
        'op_id': phone.sent.last.single['op_id'],
        'status': 'rejected',
        'reason': 'validation',
        'errors': {
          'notes': ['الملاحظات مطلوبة'],
        },
      },
    ]);
    await submit();
    expect(cubit.fieldErrors, {'notes': 'الملاحظات مطلوبة'});
    expect(await phone.ops(), isEmpty);
    cubit.updateNotes('أعد');
    expect(cubit.fieldErrors, isEmpty);

    phone.answer = FakePhone.applyAll;
    await submit();
    final ids = [
      for (final batch in phone.sent)
        (batch.single['payload'] as Map)['client_uuid'],
    ];
    expect(ids.toSet(), hasLength(1));
  });

  test('nothing is sent without a cycle, a circle or a note', () async {
    await submit(circleId: null);
    expect(cubit.state, isA<JuzExamFormValidationState>());

    cubit.selectRating(JuzExamRating.failed);
    await submit();
    expect(cubit.fieldErrors.keys, ['notes']);

    await UserSession.setAccess(
      const AccessContext(features: {'mobile_examiner': true}),
    );
    await submit();
    expect(cubit.state, isA<JuzExamFormValidationState>());
    expect(phone.net.server.requests, isEmpty);
  });

  test('the answer to a form already left is ignored', () async {
    final saving = submit();
    cubit.resetForm();
    await saving;
    expect(cubit.state, isA<JuzExamFormInitialState>());
  });
}
