import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/examiner/presentation/pages/examiner_home_page.dart';
import 'package:masjid/feature/examiner/presentation/pages/examiner_student_page.dart';
import 'package:masjid/feature/examiner/presentation/widgets/students/student_actions.dart';
import 'package:masjid/feature/exams/data/exams_repository.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/data/model/exam_input.dart';
import 'package:masjid/feature/exams/presentation/cubit/exam_form_cubit.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/presentation/pages/exam_form_page.dart';
import 'package:masjid/feature/exams/presentation/pages/student_exams_page.dart';
import 'package:masjid/feature/exams/widgets/circle_exams_tab.dart';
import 'package:masjid/feature/exams/widgets/exam_actions.dart';
import 'package:masjid/feature/exams/widgets/exam_card.dart';
import 'package:masjid/feature/student_profile/presentation/pages/student_profile_page.dart';
import 'package:masjid/feature/sync_center/presentation/pages/sync_center_page.dart';

import '../support/harness.dart';
import '../support/offline.dart';

const _examiner = AccessContext(
  abilities: {
    'can_create_juz_exam': true,
    'can_update_juz_exam': true,
    'can_delete_juz_exam': true,
    'can_create_awqaf_exam': true,
    'can_update_awqaf_exam': true,
  },
  features: {'mobile_examiner': true},
  cycleId: 2,
);

final _teacher = AccessContext(
  abilities: teacherAccess.abilities,
  features: teacherAccess.features,
  permissions: const ['index juz exams'],
  circlesCount: 1,
  cycleId: 2,
);

final _anas = ExaminerStudentModel.fromJson(const {
  'id': 1,
  'full_name': 'أنس الخطيب',
  'public_code': 'STU-ANAS0001',
  'status': 'active',
  'circle': {'id': 1, 'name': 'حلقة النور'},
});

ExamFormArgs _new(ExamType type, {int? circleId = 1}) => ExamFormArgs(
  type: type,
  studentId: 1,
  studentName: 'أنس الخطيب',
  circleId: circleId,
  circleName: 'حلقة النور',
);

void main() {
  late FakePhone phone;

  /// Answers for everything but the offline copy and the queue.
  late FutureOr<ResponseBody> Function(RequestOptions request) exams;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn(_examiner);
    phone = FakePhone()..install();
    exams = (_) => FakeServer.json(200, fixture('exams'));
    phone.answer = (request) async {
      if (request.path.contains('juz-exams')) return exams(request);
      if (request.path.endsWith('/teacher/students')) {
        return FakeServer.json(200, {
          'data': [
            {
              'id': 1,
              'full_name': 'أنس الخطيب',
              'public_code': 'STU-ANAS0001',
              'status': 'inactive',
              'circle': {'id': 1, 'name': 'حلقة النور'},
            },
          ],
          'status': true,
        });
      }
      if (request.path.endsWith('/students/1')) {
        return FakeServer.json(200, fixture('student_profile'));
      }
      return FakePhone.applyAll(request);
    };
  });

  List<RequestOptions> asked([String method = 'GET']) => [
    for (final request in phone.net.server.requests)
      if (request.path.contains('juz-exams') && request.method == method)
        request,
  ];

  List<Exam> fixtureExams() => [
    for (final row in fixture('exams')['data'] as List)
      Exam.fromJson(row as Map<String, dynamic>),
  ];

  /// The server refuses whatever is sent, with a message about [field].
  void refuse(String field, String message, {String reason = 'validation'}) =>
      phone.answer = (_) async => FakePhone.syncAnswer([
        {
          'op_id': phone.sent.last.single['op_id'],
          'status': 'rejected',
          'reason': reason,
          'errors': {
            field: [message],
          },
        },
      ]);

  group('reading', () {
    tearDown(() => phone.dispose());

    test('an exam of a server without the Awqaf fields is a juz exam', () {
      final exam = Exam.fromJson(const {
        'id': 1,
        'juz_number': 30,
        'rating': 'good',
      });
      expect(exam.isAwqaf, isFalse);
      expect(exam.rangeLabel, 'الجزء 30');
      expect(scoreLabel(exam.score, exam.maxScore), isNull);
    });

    test('marks are read as typed, and rated as the server does', () {
      expect(ExamRating.ofScore(90, 100), ExamRating.excellent);
      expect(ExamRating.ofScore(89.9, 100), ExamRating.veryGood);
      expect(ExamRating.ofScore(35, 50), ExamRating.good);
      expect(ExamRating.ofScore(69, 100), ExamRating.failed);
      expect(scoreLabel(92.5, 100.0), ltr('92.5 / 100'));
    });

    test('each list asks the address that knows its students', () async {
      final repository = getIt<ExamsRepository>();
      const filter = ExamFilter(
        type: ExamType.awqaf,
        rating: ExamRating.good,
        from: '2026-12-01',
        order: ExamOrder.oldest,
      );
      Future<(String, Map<String, dynamic>)> ask(ExamScope scope) async {
        await repository.page(scope, filter, page: 3);
        return (asked().last.path, asked().last.queryParameters);
      }

      final (circle, query) = await ask(const CircleExams(4));
      expect(circle, endsWith('v1/juz-exams'));
      expect(query, {
        'exam_type': 'awqaf',
        'rating': 'good',
        'date_from': '2026-12-01',
        'order_by': 'passed_at',
        'order_direction': 'asc',
        'circle_id': 4,
        'page': 3,
        'per_page': 20,
      });
      final (own, ownQuery) = await ask(const OwnStudentExams(1));
      expect(own, circle);
      expect(ownQuery['student_id'], 1);
      final (mosque, mosqueQuery) = await ask(const MosqueExams());
      expect(mosque, endsWith('/teacher/juz-exams'));
      expect(mosqueQuery['cycle_id'], 2);
      // A student's history is not cut at this cycle.
      final (_, history) = await ask(const MosqueStudentExams(1));
      expect(history['student_id'], 1);
      expect(history.containsKey('cycle_id'), isFalse);
    });

    test('the filter outlives a failure, a retry and a refresh', () async {
      final cubit = ExamsCubit(
        repository: getIt(),
        scope: const CircleExams(1),
      );
      exams = (_) => FakeServer.error(500, 'عطل');
      await cubit.filterBy(const ExamFilter(rating: ExamRating.good));
      expect(cubit.state.items, isNull);
      exams = (_) => FakeServer.json(200, fixture('exams'));
      await cubit.refresh();
      expect(cubit.state.items, isNotEmpty);
      phone.offline = true;
      await cubit.refresh();
      expect(cubit.state.items, isNotEmpty);
      expect(cubit.state.failure, isA<OfflineFailure>());
      for (final request in asked()) {
        expect(request.queryParameters['rating'], 'good');
      }
      await cubit.close();
    });

    test('one juz is not looked for among ministry exams', () {
      const filter = ExamFilter(juz: 5, rating: ExamRating.good);
      expect(filter.withType(ExamType.juz).juz, 5);
      final awqaf = filter.withType(ExamType.awqaf);
      expect((awqaf.juz, awqaf.rating), (null, ExamRating.good));
    });

    test('the teacher finds the exams, others do not', () {
      expect(CircleTab.visibleFor(_teacher), contains(CircleTab.exams));
      expect(
        CircleTab.visibleFor(teacherAccess),
        isNot(contains(CircleTab.exams)),
      );
    });

    test('changes need the right, and an open cycle', () {
      final [awqaf, juz, ...] = fixtureExams();
      expect(ExamAction.allowedFor(juz, _examiner), ExamAction.values);
      // Deleting a ministry exam is a permission of its own.
      expect(ExamAction.allowedFor(awqaf, _examiner), [ExamAction.edit]);
      expect(ExamAction.allowedFor(juz, _teacher), isEmpty);
      final next = AccessContext(abilities: _examiner.abilities, cycleId: 3);
      expect(ExamAction.allowedFor(juz, next), isEmpty);
    });
  });

  group('recording', () {
    ExamFormCubit form(ExamFormArgs args) => ExamFormCubit(
      repository: getIt(),
      args: args,
      now: () => DateTime(2026, 12, 24, 23),
    );

    ExamFormCubit juzForm({int? circleId = 1}) =>
        form(_new(ExamType.juz, circleId: circleId))
          ..edit('juz_number', (d) => d.copyWith(toJuz: 29))
          ..edit('rating', (d) => d.copyWith(rating: ExamRating.excellent));

    ExamFormCubit awqafForm() => form(_new(ExamType.awqaf))
      ..edit('from_juz', (d) => d.copyWith(fromJuz: 28))
      ..edit('to_juz', (d) => d.copyWith(toJuz: 30))
      ..edit('score', (d) => d.copyWith(score: '٩٢٫٥'))
      ..edit('examiner_name', (d) => d.copyWith(examinerName: ' لجنة '));

    Map<String, dynamic> payload() =>
        phone.sent.last.single['payload'] as Map<String, dynamic>;

    tearDown(() => phone.dispose());

    test('T1: a juz exam is sent as before, without Awqaf fields', () async {
      final cubit = juzForm();
      await cubit.save();
      expect(cubit.state.outcome, isA<SaveApplied>());
      expect(payload()..remove('client_uuid'), {
        'cycle_id': 2,
        'circle_id': 1,
        'student_id': 1,
        'juz_number': 29,
        'rating': 'excellent',
        'passed_at': '2026-12-24',
      });
      await cubit.close();
    });

    test('T1: an Awqaf exam is sent with its mark, not a rating', () async {
      final cubit = awqafForm();
      expect(cubit.state.draft.expectedRating, ExamRating.excellent);
      await cubit.save();
      expect(payload()..remove('client_uuid'), {
        'cycle_id': 2,
        'circle_id': 1,
        'student_id': 1,
        'exam_type': 'awqaf',
        'from_juz': 28,
        'to_juz': 30,
        'score': 92.5,
        'max_score': 100,
        'passed_at': '2026-12-24',
        'examiner_name': 'لجنة',
      });
      await cubit.close();
    });

    test('T2: everything missing is said at once, and nothing sent', () async {
      final empty = form(_new(ExamType.awqaf));
      await empty.save();
      expect(empty.state.errors.keys, {
        'from_juz',
        'to_juz',
        'score',
        'examiner_name',
      });
      final wrong = awqafForm()
        ..edit('to_juz', (d) => d.copyWith(toJuz: 27))
        ..edit('score', (d) => d.copyWith(score: '120'));
      await wrong.save();
      expect(wrong.state.errors.keys, {'to_juz', 'score'});
      final juz = form(_new(ExamType.juz));
      await juz.save();
      expect(juz.state.errors.keys, {'juz_number', 'rating'});
      expect(phone.sent, isEmpty);
      for (final cubit in [empty, wrong, juz]) {
        await cubit.close();
      }
    });

    test('T2: a failed exam needs a note, until the mark is raised', () async {
      final cubit = awqafForm()..edit('score', (d) => d.copyWith(score: '60'));
      await cubit.save();
      expect(cubit.state.errors.keys, {'notes'});
      cubit.edit('score', (d) => d.copyWith(score: '75'));
      expect(cubit.state.errors, isEmpty);
      await cubit.save();
      expect(payload()['score'], 75);
      await cubit.close();
    });

    test('T3: a refusal stays by its field; a retry adds no second', () async {
      final cubit = awqafForm();
      refuse('passed_at', 'سُجّل هذا الاختبار من قبل');
      await cubit.save();
      expect(cubit.state.errors, {'passed_at': 'سُجّل هذا الاختبار من قبل'});
      expect(await phone.ops(), isEmpty);
      cubit.edit(
        'passed_at',
        (d) => d.copyWith(passedAt: DateTime(2026, 12, 23)),
      );
      expect(cubit.state.errors, isEmpty);
      phone.answer = FakePhone.applyAll;
      await cubit.save();
      expect({
        for (final batch in phone.sent)
          (batch.single['payload'] as Map)['client_uuid'],
      }, hasLength(1));
      await cubit.close();
    });

    test('T4: waits on the phone without a connection', () async {
      phone.offline = true;
      final cubit = awqafForm();
      await cubit.save();
      expect(cubit.state.outcome, isA<SaveQueued>());
      expect((await phone.ops()).single.studentName, 'أنس الخطيب');
      await cubit.close();
    });

    test('a student in no circle cannot be examined, and is told', () async {
      final cubit = juzForm(circleId: null);
      await cubit.save();
      expect(cubit.state.failure!.message, contains('غير مسجّل في أي حلقة'));
      await UserSession.setAccess(
        const AccessContext(features: {'mobile_examiner': true}),
      );
      final noCycle = juzForm();
      await noCycle.save();
      expect(noCycle.state.failure!.message, contains('دورة'));
      expect(phone.sent, isEmpty);
      await cubit.close();
      await noCycle.close();
    });

    test('the answer to a form already left is ignored', () async {
      final cubit = juzForm();
      final saving = cubit.save();
      await cubit.close();
      await saving;
      expect(cubit.state.saving, isTrue);
    });

    test('a change sends every field, an emptied one as well', () async {
      exams = (_) => FakeServer.json(200, fixture('exam_updated'));
      final awqaf = fixtureExams().first;
      final cubit = form(ExamFormArgs.edit(awqaf))
        ..edit('certificate_no', (d) => d.copyWith(certificateNo: ''));
      await cubit.save();
      expect(cubit.state.outcome, isA<SaveApplied>());
      final request = asked('PUT').single;
      expect(request.path, endsWith('/teacher/juz-exams/${awqaf.id}'));
      final data = request.data as Map;
      expect(data, containsPair('certificate_no', null));
      expect(data, containsPair('score', 92));
      expect(data.keys, isNot(contains('rating')));
      expect(phone.sent, isEmpty);
      await cubit.close();
    });

    test('a change is never kept for later', () async {
      phone.offline = true;
      final cubit = form(ExamFormArgs.edit(fixtureExams()[1]));
      await cubit.save();
      expect(cubit.state.outcome, isNull);
      expect(cubit.state.failure, isA<OfflineFailure>());
      expect(await phone.ops(), isEmpty);
      await cubit.close();
    });

    test('a corrected exam takes the place of the refused one', () async {
      phone.offline = true;
      final first = juzForm();
      await first.save();
      phone.offline = false;
      refuse('juz_number', 'مسجّل من قبل');
      await phone.engine.sync();
      final refused = (await phone.ops()).single;
      expect(refused.state, OpState.rejected);

      final fix = form(
        ExamFormArgs.correct(
          ExamInput.fromJson(refused.payload),
          studentName: 'أنس الخطيب',
          replaces: refused.entityId,
        ),
      );
      // Refused once more: the old one is still there to correct.
      await fix.save();
      expect((await phone.ops()).single.entityId, refused.entityId);

      phone.answer = FakePhone.applyAll;
      fix.edit('juz_number', (d) => d.copyWith(toJuz: 28));
      await fix.save();
      expect(payload()['juz_number'], 28);
      expect(
        (await phone.ops()).where((op) => op.state == OpState.rejected),
        isEmpty,
      );
      await first.close();
      await fix.close();
    });
  });

  group('screens', () {
    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10)); // toasts
      await during(tester, phone.dispose);
      await tester.pump();
    }

    Future<void> show(WidgetTester tester, Widget screen) async {
      await pumpScreen(tester, screen);
      await settle(tester);
    }

    testWidgets('T4: a ministry exam is told apart by its tag and mark', (
      tester,
    ) async {
      await show(tester, ExaminerStudentPage(student: _anas));
      expect(find.text('اختبار الأجزاء 28–30'), findsOneWidget);
      expect(find.textContaining('92 / 100'), findsOneWidget);
      expect(find.text('المختبِر: لجنة الأوقاف'), findsOneWidget);
      expect(find.text('اختبار الجزء 30'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('T3: the type buttons ask the server again', (tester) async {
      await show(tester, ExaminerStudentPage(student: _anas));
      await tester.tap(
        find.descendant(
          of: find.byType(SegmentedButton<ExamType?>),
          matching: find.text('أوقاف'),
        ),
      );
      await settle(tester);
      expect(asked().last.queryParameters['exam_type'], 'awqaf');
      await stop(tester);
    });

    testWidgets('the filter opens with what was chosen, and can be cleared', (
      tester,
    ) async {
      await show(tester, ExaminerStudentPage(student: _anas));
      Future<void> tap(String text) async {
        await tester.ensureVisible(find.text(text).last);
        await tester.tap(find.text(text).last);
        await settle(tester);
      }

      await tap('تصفية');
      await tap(ExamRating.failed.label);
      await tap('تطبيق');
      expect(asked().last.queryParameters['rating'], 'failed');
      await tap('تصفية');
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, ExamRating.failed.label),
      );
      expect(chip.selected, isTrue);
      await tap('إزالة التصفية');
      expect(asked().last.queryParameters.containsKey('rating'), isFalse);
      await stop(tester);
    });

    testWidgets('the type is asked only of who may record both', (
      tester,
    ) async {
      ExamType? chosen;
      Future<void> actions(AccessContext access) => show(
        tester,
        StudentActions(
          student: _anas,
          access: access,
          onExam: (type) => chosen = type,
        ),
      );
      await actions(examinerAccess);
      await tester.tap(find.text('اختبار'));
      await settle(tester);
      expect(chosen, ExamType.juz);

      await actions(_examiner);
      await tester.tap(find.text('اختبار'));
      await settle(tester);
      await tester.tap(find.text('اختبار أوقاف'));
      await settle(tester);
      expect(chosen, ExamType.awqaf);
      await stop(tester);
    });

    testWidgets('an exam is deleted after a question', (tester) async {
      await show(tester, ExaminerStudentPage(student: _anas));
      exams = (request) => request.method == 'DELETE'
          ? FakeServer.json(200, {'data': null, 'status': true})
          : FakeServer.json(200, {'data': <Object>[], 'status': true});
      await tester.tap(find.byTooltip('خيارات الاختبار').at(1));
      await settle(tester);
      await tester.tap(find.text('حذف'));
      await settle(tester);
      expect(asked('DELETE'), isEmpty);
      await tester.tap(find.text('حذف').last);
      await settle(tester);
      expect(asked('DELETE').single.path, endsWith('/teacher/juz-exams/1'));
      expect(find.byType(ExamCard), findsNothing);
      await stop(tester);
    });

    testWidgets('the form shows the errors and the expected rating', (
      tester,
    ) async {
      await show(tester, ExamFormPage(args: _new(ExamType.awqaf)));
      expect(find.text('تسجيل اختبار أوقاف'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '85');
      await tester.pump();
      expect(find.text(ExamRating.veryGood.label), findsOneWidget);
      await tester.ensureVisible(find.text('حفظ الاختبار'));
      await tester.tap(find.text('حفظ الاختبار'));
      await tester.pump();
      expect(find.text('اكتب اسم المختبِر'), findsOneWidget);
      expect(phone.sent, isEmpty);
      await stop(tester);
    });

    testWidgets('a refused exam can be corrected from the sync centre', (
      tester,
    ) async {
      await during(tester, () async {
        phone.offline = true;
        await getIt<ExamsRepository>().create(
          const ExamInput(
            type: ExamType.awqaf,
            cycleId: 2,
            circleId: 1,
            studentId: 1,
            fromJuz: 28,
            toJuz: 30,
            score: 92,
            maxScore: 100,
            passedAt: '2026-12-24',
          ),
          clientUuid: 'refused',
          studentName: 'أنس الخطيب',
        );
        phone.offline = false;
        refuse('examiner_name', 'مطلوب');
        await phone.engine.sync();
      });
      await show(tester, const SyncCenterPage());
      expect(find.text('اختبار أوقاف'), findsOneWidget);
      expect(
        find.text('الأجزاء 28–30، ${ltr('92 / 100')}، ${ltr('2026-12-24')}'),
        findsOneWidget,
      );
      expect(find.text('تعديل'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('T2: the teacher reads the circle\'s exams, by student', (
      tester,
    ) async {
      await during(tester, () => signIn(_teacher));
      await show(
        tester,
        BlocProvider(
          create: (_) =>
              CircleStudentsCubit(repository: getIt(), circleId: 1)..load(),
          child: const CircleExamsTab(circleId: 1),
        ),
      );
      expect(find.text('أنس الخطيب'), findsWidgets);
      expect(find.byTooltip('خيارات الاختبار'), findsNothing);
      expect(asked().single.queryParameters['circle_id'], 1);
      await tester.tap(find.text('تصفية'));
      await settle(tester);
      expect(find.text('كل الطلاب'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('T5: the profile shows five exams and a way to all', (
      tester,
    ) async {
      final one = (fixture('exams')['data'] as List).first as Map;
      exams = (_) => FakeServer.json(200, {
        'data': [
          for (var id = 1; id <= 7; id++) {...one, 'id': id},
        ],
        'status': true,
      });
      await during(tester, () => signIn(_teacher));
      await show(tester, const StudentProfilePage(studentId: 1));
      expect(find.byType(ExamCard), findsNWidgets(5));
      expect(find.text('عرض الكل'), findsOneWidget);
      expect(asked().single.queryParameters['student_id'], 1);

      await during(tester, () => signIn(teacherAccess));
      await tester.pump();
      expect(find.byType(ExamCard), findsNothing);
      await stop(tester);
    });

    testWidgets('the profile without the right asks for no exams', (
      tester,
    ) async {
      await during(tester, signIn);
      await show(tester, const StudentProfilePage(studentId: 1));
      expect(asked(), isEmpty);
      await stop(tester);
    });

    testWidgets('the mosque\'s exams are asked for when opened', (
      tester,
    ) async {
      await show(tester, const ExaminerHomePage());
      expect(asked(), isEmpty);
      await tester.tap(find.text('الاختبارات'));
      await settle(tester);
      expect(find.byType(ExamCard), findsWidgets);
      expect(find.byTooltip('تسجيل الخروج'), findsOneWidget);
      await tester.tap(find.text('طلاب المسجد').last);
      await settle(tester);
      await tester.tap(find.text('الاختبارات').last);
      await settle(tester);
      expect(asked(), hasLength(2));
      await stop(tester);
    });

    testWidgets('everything fits a small phone with large text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final screen in [
        ExaminerStudentPage(student: _anas),
        const StudentExamsPage(studentId: 1, studentName: 'عبد الرحمن الخطيب'),
        ExamFormPage(args: _new(ExamType.awqaf)),
        ExamFormPage(args: _new(ExamType.juz)),
        const ExaminerHomePage(),
      ]) {
        await show(tester, screen);
        tester.view.physicalSize = const Size(320, 640);
        await settle(tester);
        expect(tester.takeException(), isNull, reason: '$screen');
        if (find.text('تصفية').evaluate().isNotEmpty) {
          await tester.ensureVisible(find.text('تصفية'));
          await tester.tap(find.text('تصفية'));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'filter, $screen');
        }
        await tester.pumpWidget(const SizedBox());
      }
      // The same without a connection.
      phone.offline = true;
      await show(tester, const ExaminerHomePage());
      tester.view.physicalSize = const Size(320, 640);
      await settle(tester);
      expect(find.text('إعادة المحاولة'), findsWidgets);
      expect(tester.takeException(), isNull);
      await stop(tester);
    });
  });
}
