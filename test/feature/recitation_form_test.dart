import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_model.dart';
import 'package:masjid/feature/recitation_form/data/remote/recitation_form_service.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_cubit.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid/feature/recitation_form/presentation/pages/recitation_form_page.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_confirm_button.dart';

import '../support/harness.dart';

typedef _Answer = Either<Failure, RecitationModel>;

class _Service implements RecitationFormService {
  _Service(this.answers);
  final List<_Answer> answers;
  final List<(RecitationInput, String)> calls = [];
  Duration delay = Duration.zero;

  @override
  Future<_Answer> createRecitation(
    RecitationInput input, {
    required String clientUuid,
  }) async {
    calls.add((input, clientUuid));
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return answers[calls.length - 1];
  }
}

final _saved = RecitationModel.fromJson(
  fixture('recitation_created')['data'] as Map<String, dynamic>,
);

const _overlap = ValidationFailure('مسجلة', {
  'from_page': ['الصفحات مسجلة مسبقًا'],
}, 'overlapping_page_range');

Future<void> _submit(RecitationFormCubit cubit) => cubit.submit(
  cycleId: 2,
  circleId: 1,
  studentId: 1,
  recitedAt: '2026-12-24',
);

RecitationFormCubit _filled(RecitationFormService service) =>
    RecitationFormCubit(recitationService: service)
      ..updateToPage(7)
      ..updateFromPage(6)
      ..selectRating(RecitationRating.excellent);

void main() {
  test('422 shows the field error and keeps every input', () async {
    final cubit = _filled(_Service([const Left(_overlap)]));
    await _submit(cubit);
    final s = cubit.state;
    expect(s.fieldErrors, {'from_page': 'الصفحات مسجلة مسبقًا'});
    expect(
      (s.fromPage, s.toPage, s.rating),
      (6, 7, RecitationRating.excellent),
    );
    expect(s.canSubmit, isTrue);

    cubit.selectRating(RecitationRating.good);
    expect(cubit.state.fieldErrors, isNotEmpty);
    cubit.updateToPage(8);
    expect(cubit.state.fieldErrors, isEmpty);
    await cubit.close();
  });

  test('a retry reuses the key; new data and a new save do not', () async {
    final service = _Service([
      const Left(TimeoutFailure()),
      const Left(TimeoutFailure()),
      const Left(TimeoutFailure()),
      Right(_saved),
      Right(_saved),
    ]);
    final cubit = _filled(service);
    await _submit(cubit);
    await _submit(cubit);
    cubit.updateToPage(9);
    await _submit(cubit);
    await _submit(cubit);
    await _submit(cubit);

    final keys = service.calls.map((c) => c.$2).toList();
    expect(keys[1], keys[0]);
    expect(keys[2], isNot(keys[0]));
    expect(keys[3], keys[2]);
    expect(keys[4], isNot(keys[3]));
    await cubit.close();
  });

  test('pressing save twice sends one request', () async {
    final service = _Service([Right(_saved)])
      ..delay = const Duration(milliseconds: 10);
    final cubit = _filled(service);
    await Future.wait([_submit(cubit), _submit(cubit)]);
    expect(service.calls, hasLength(1));
    await cubit.close();
  });

  testWidgets('429 turns the button off for as long as asked', (tester) async {
    final cubit = _filled(_Service([Left(RateLimitedFailure(null, 5))]));
    await _submit(cubit);
    expect(cubit.state.canSubmit, isFalse);
    cubit.updateToPage(10);
    expect(cubit.state.canSubmit, isFalse, reason: 'editing does not skip it');
    await tester.pump(const Duration(seconds: 5));
    expect(cubit.state.canSubmit, isTrue);
    expect(cubit.state.toPage, 10);
    await cubit.close();
  });

  test('closing the form while saving does not break', () async {
    final service = _Service([Right(_saved)])
      ..delay = const Duration(milliseconds: 5);
    final cubit = _filled(service);
    final saving = _submit(cubit);
    await cubit.close();
    await saving;
  });

  test('the request matches what the server expects', () async {
    await _signInFor();
    final net = fakeApi(
      (_) async => FakeServer.json(201, fixture('recitation_created')),
    );
    final result = await RecitationFormServiceImpl(apiConsumer: net.api)
        .createRecitation(
          const RecitationInput(
            cycleId: 2,
            circleId: 1,
            studentId: 1,
            recitationType: 'pages',
            rating: 'excellent',
            recitedAt: '2026-12-24',
            fromPage: 6,
            toPage: 7,
          ),
          clientUuid: 'u1',
        );
    expect(result.isRight(), isTrue);
    final request = net.server.requests.single;
    expect(request.headers['Idempotency-Key'], 'u1');
    expect(request.data, {
      'cycle_id': 2,
      'circle_id': 1,
      'student_id': 1,
      'recitation_type': 'pages',
      'from_page': 6,
      'to_page': 7,
      'rating': 'excellent',
      'recited_at': '2026-12-24',
      'client_uuid': 'u1',
    });
  });

  group('screen', () {
    Future<_Service> open(WidgetTester tester, List<_Answer> answers) async {
      final service = _Service(answers);
      if (getIt.isRegistered<RecitationFormService>()) {
        getIt.unregister<RecitationFormService>();
      }
      getIt.registerSingleton<RecitationFormService>(service);
      await pumpScreen(
        tester,
        const RecitationFormPage(
          studentId: 1,
          studentName: 'أنس',
          circleId: 1,
          cycleId: 2,
        ),
      );
      return service;
    }

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(find.text('ممتاز'));
      await tester.tap(find.text('ممتاز'));
      await tester.pump();
      await tester.ensureVisible(find.byType(RecitationConfirmButton));
      await tester.tap(find.byType(RecitationConfirmButton));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shows the error under the page field', (tester) async {
      await open(tester, [const Left(_overlap)]);
      await save(tester);
      final error = find.text('الصفحات مسجلة مسبقًا');
      expect(error, findsOneWidget);
      expect(
        tester.getTopLeft(error).dy,
        greaterThan(tester.getTopLeft(find.text('من صفحة')).dy),
      );
      expect(
        tester.getTopLeft(error).dy,
        lessThan(tester.getTopLeft(find.text('إلى صفحة')).dy),
      );
    });

    testWidgets('offline: notes stay and retry sends the same key', (
      tester,
    ) async {
      final service = await open(tester, [
        const Left(OfflineFailure()),
        const Left(OfflineFailure()),
      ]);
      await tester.enterText(find.byType(TextField).last, 'أحسنت');
      await save(tester);
      expect(find.text('أحسنت'), findsOneWidget);

      final retry = find.text('إعادة المحاولة');
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pump();
      await tester.pump();
      expect(service.calls, hasLength(2));
      expect(service.calls[1].$2, service.calls[0].$2);
      expect(service.calls[1].$1.notes, 'أحسنت');
    });

    testWidgets('an error about the student goes to the banner', (
      tester,
    ) async {
      await open(tester, [
        const Left(
          ValidationFailure('م', {
            'student_id': ['الطالب غير نشط'],
          }),
        ),
      ]);
      await save(tester);
      expect(find.text('الطالب غير نشط'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsNothing);
    });
  });
}

Future<void> _signInFor() async {
  useFakeSession();
  await signIn();
}
