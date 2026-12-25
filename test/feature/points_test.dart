import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/students_tab.dart';
import 'package:masjid/feature/circles/widgets/students_toolbar.dart';
import 'package:masjid/feature/points/data/model/deductions.dart';
import 'package:masjid/feature/points/data/model/point_entry.dart';
import 'package:masjid/feature/points/data/model/points_scope.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';
import 'package:masjid/feature/points/presentation/cubit/deduct_points_cubit.dart';
import 'package:masjid/feature/points/presentation/cubit/grant_reward_cubit.dart';
import 'package:masjid/feature/points/presentation/cubit/points_ledger_cubit.dart';
import 'package:masjid/feature/points/presentation/pages/points_ledger_page.dart';
import 'package:masjid/feature/points/presentation/pages/reward_grants_page.dart';
import 'package:masjid/feature/points/widgets/point_entry_tile.dart';
import 'package:masjid/feature/points/widgets/reward_budget_card.dart';
import 'package:masjid/feature/recitation/data/student_lookup_repository.dart';
import 'package:masjid/feature/student_profile/presentation/pages/student_profile_page.dart';

import '../support/harness.dart';
import '../support/offline.dart';

AccessContext _access({bool rewards = true, bool deductions = true}) =>
    AccessContext(
      abilities: {
        ...teacherAccess.abilities,
        'can_grant_rewards': rewards,
        'can_deduct_points': deductions,
      },
      features: teacherAccess.features,
      circlesCount: 1,
      cycleId: 2,
      pointsYearId: 1,
      pointsYearName: '2026 – 2027',
    );

void main() {
  late FakePhone phone;

  /// Answers by the end of the address; the rest is the usual server.
  late Map<String, FutureOr<ResponseBody> Function(RequestOptions)> server;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn(_access());
    phone = FakePhone()..install();
    ResponseBody ok(String name) => FakeServer.json(200, fixture(name));
    server = {
      '/reward-budget': (_) => ok('reward_budget'),
      '/deduction-preview': (_) => ok('deduction_preview'),
      '/point-transactions': (_) => ok('points_ledger'),
      '/students/1': (_) => ok('student_profile'),
      '/rewards': (request) =>
          ok(request.method == 'POST' ? 'reward_granted' : 'reward_grants'),
      '/deductions': (_) => ok('deduction_saved'),
      '/deductions/11': (_) => FakeServer.json(200, {
        'data': {
          'balance': {'total': 180},
        },
      }),
    };
    phone.answer = (request) async {
      final path = request.path;
      for (final MapEntry(key: end, value: answer) in server.entries) {
        if (path.endsWith(end)) return answer(request);
      }
      return FakePhone.applyAll(request);
    };
  });

  List<RequestOptions> requests(String end, [String method = 'POST']) => [
    for (final r in phone.net.server.requests)
      if (r.path.endsWith(end) && r.method == method) r,
  ];

  group('what the server says', () {
    tearDown(() => phone.dispose());

    test('numbers may be whole, decimal or missing', () {
      for (final (value, total) in [(null, 0), (12, 12), (12.0, 12)]) {
        final points = StudentPoints.fromJson({'total': value});
        expect((points.total, points.cycleTotal), (total, total));
        expect(points.rankInCircle, isNull);
      }
      expect(RewardBudget.fromJson(const {}).canGrant, isFalse);
      expect(DeductionPreview.fromJson(const {}).enabled, isFalse);
    });

    test('a balance is named after its year, or the cycle without one', () {
      PointsScope of(Map<String, dynamic> cycle, Map<String, dynamic>? year) =>
          PointsScope.current(
            AccessContext.decode(
              AccessContext.fromAuthData({
                'active_cycle': {'id': 2, 'name': 'الشتاء', ...cycle},
                'active_points_year': year,
              }).encode(),
            ),
          );
      const year = {'id': 1, 'name': '1447'};
      expect(of({}, null).label, 'رصيد الدورة');
      expect(of({'points_year_id': 1}, year).label, 'رصيد سنة 1447');
      // The open year is not the one this cycle belongs to.
      expect(of({'points_year_id': 7}, year).label, 'رصيد السنة');
      expect(of({}, year).label, 'رصيد الدورة');
    });

    test('everyone can get no more than the tightest limit', () {
      RewardBudget budget({int remaining = 30, int perGrant = 20}) =>
          RewardBudget(
            canGrant: true,
            remaining: remaining,
            maxPerGrant: perGrant,
            leftByStudent: const {1: 6, 2: 3, 3: 0},
          );
      expect(budget().maxFor([1]), 6);
      expect(budget().maxFor([1, 2]), 3);
      expect(budget(perGrant: 2).maxFor([1, 2]), 2);
      expect(budget(remaining: 5).maxFor([1, 2]), 2);
      expect(budget().maxFor([1, 3]), 0);
      expect(budget().maxFor([1, 99]), 0, reason: 'not in the circle');
      expect(budget(remaining: -4).maxFor([1]), 0);
      expect(budget().maxFor([]), 0);
    });

    test('students can be listed by points, equals staying by name', () {
      LocalStudent student(int id, int? points) => LocalStudent(
        circleId: 1,
        id: id,
        fullName: '$id',
        publicCode: '',
        status: 'active',
        pointsTotal: points,
      );
      final byName = [student(1, 5), student(2, 9), student(3, 5)];
      List<int> ids(StudentOrder order) => [
        for (final s in order.sort(byName)!) s.id,
      ];
      expect(ids(StudentOrder.name), [1, 2, 3]);
      expect(ids(StudentOrder.points), [2, 1, 3]);
    });

    test('points are kept on the phone, except for helped circles', () async {
      phone.answer = FakePhone.withHelpedCircle;
      await phone.engine.refresh();
      final circles = getIt<CirclesRepository>();
      final own = await circles.watchStudents(1).first;
      expect(own!.map((s) => s.pointsTotal), [180, 5, 28]);
      expect((await circles.watchStudents(3).first)!.single.pointsTotal, null);
      expect(await circles.circleOf(1), 1);
      expect(await circles.circleOf(5), isNull, reason: 'only helped');
    });

    test('a scanned card brings the balance', () async {
      await phone.engine.refresh();
      phone.offline = true;
      final found = await getIt<StudentLookupRepository>().byCode(
        'STU-ANAS0001',
      );
      expect(found.getOrElse(() => fail('$found')).points, 180);
    });
  });

  group('the ledger', () {
    tearDown(() => phone.dispose());

    PointsLedgerCubit ledger() =>
        PointsLedgerCubit(service: getIt(), studentId: 1);

    test('asks for the year, or for the running cycle alone', () async {
      final cubit = ledger();
      await cubit.load();
      expect(cubit.summary!.total, 180);
      expect(cubit.summary!.scope.label, 'رصيد سنة 2026 – 2027');
      await cubit.filterBy(
        const LedgerFilter(onlyCycle: true, from: '2026-12-01')
            .toggled(PointType.reward)
            .toggled(PointType.deduction)
            .toggled(PointType.reward),
      );
      final [first, last] = requests('/point-transactions', 'GET');
      expect(first.queryParameters.keys, ['page', 'per_page']);
      expect(last.queryParameters['cycle_id'], 2);
      expect(last.queryParameters['from'], '2026-12-01');
      expect(
        Uri.decodeFull('${last.uri}'),
        contains('source_types[]=teacher_deduction'),
      );
      await cubit.close();
    });

    test('a late answer never shows the total of an older filter', () async {
      final slow = Completer<ResponseBody>();
      final empty = fixture('points_ledger');
      empty['data'] = <Object>[];
      ((empty['meta'] as Map)['summary'] as Map)['total'] = 7;
      var calls = 0;
      server['/point-transactions'] = (_) =>
          calls++ == 0 ? slow.future : FakeServer.json(200, empty);
      final cubit = ledger();
      final first = cubit.load();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await cubit.filterBy(const LedgerFilter(onlyCycle: true));
      slow.complete(FakeServer.json(200, fixture('points_ledger')));
      await first;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(cubit.summary!.total, 7);
      expect(cubit.state.items, isEmpty);
      await cubit.close();
    });

    test('an error can be tried again', () async {
      phone.offline = true;
      final cubit = ledger();
      await cubit.load();
      expect(cubit.state.failure, isA<OfflineFailure>());
      expect(cubit.state.items, isNull);
      phone.offline = false;
      await cubit.load();
      expect(cubit.state.items, hasLength(5));
      await cubit.close();
    });
  });

  group('a reward', () {
    tearDown(() => phone.dispose());

    Future<GrantRewardCubit> form(List<int> students) async {
      final budget = RewardBudgetCubit(service: getIt(), circleId: 1);
      addTearDown(budget.close);
      await budget.load();
      final cubit = GrantRewardCubit(budget: budget, studentIds: students);
      addTearDown(cubit.close);
      return cubit;
    }

    test('goes to every chosen student and updates the budget', () async {
      final cubit = await form([1, 2]);
      final reasons = cubit.budget.state.data!.reasons;
      expect(cubit.state.canSave(max: cubit.max), isFalse);
      cubit
        ..setPoints(5)
        ..setReason(reasons[1]);
      await cubit.save();
      expect((requests('/rewards').single.data as Map)['items'], [
        for (final id in [1, 2])
          {'student_id': id, 'points': 5, 'reason_code': 'good_behavior'},
      ]);
      expect(cubit.state.result, isNotNull);
      expect(cubit.budget.state.data!.canGrant, isTrue);
      expect(cubit.budget.state.data!.remaining, 22);
      expect(cubit.budget.state.data!.maxFor([1]), 1);
    });

    test('«أخرى» needs a note', () async {
      final cubit = await form([1]);
      cubit.setReason(cubit.budget.state.data!.reasons.last);
      expect(cubit.state.canSave(max: 6), isFalse);
      cubit.setNote('  ');
      expect(cubit.state.canSave(max: 6), isFalse);
      cubit.setNote(' ساعد في التنظيم ');
      await cubit.save();
      final item =
          ((requests('/rewards').single.data as Map)['items'] as List).single;
      expect((item as Map)['note'], 'ساعد في التنظيم');
    });

    test('422 keeps the inputs, marks the field, reloads limits', () async {
      server['/rewards'] = (_) => FakeServer.error(
        422,
        'تجاوز الحد',
        code: 'reward_student_cap_exceeded',
        data: {
          'items.0.points': ['تبقّى له 2 نقطة'],
        },
      );
      final cubit = await form([1]);
      cubit
        ..setPoints(5)
        ..setReason(cubit.budget.state.data!.reasons.first);
      await cubit.save();
      final state = cubit.state;
      expect(state.errorOf('points'), 'تبقّى له 2 نقطة');
      expect(state.errorOf('note'), isNull);
      expect(state.points, 5);
      expect(state.reason, isNotNull);
      expect(state.saving, isFalse);
      // The form does not wait for the new limits.
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(requests('/reward-budget', 'GET'), hasLength(2));
      cubit.setPoints(2);
      expect(cubit.state.errorOf('points'), isNull);
    });

    test('a lost answer can only be repeated, with the same id', () async {
      var calls = 0;
      server['/rewards'] = (request) => calls++ == 0
          ? throw DioException.receiveTimeout(
              timeout: Duration.zero,
              requestOptions: request,
            )
          : FakeServer.json(200, fixture('reward_granted'));
      final cubit = await form([1]);
      cubit
        ..setPoints(5)
        ..setReason(cubit.budget.state.data!.reasons.first);
      await cubit.save();
      expect(cubit.state.unconfirmed, isTrue);

      // Still not known after the connection went, and nothing can change.
      phone.offline = true;
      await cubit.save();
      cubit.setPoints(2);
      expect((cubit.state.unconfirmed, cubit.state.points), (true, 5));

      phone.offline = false;
      await cubit.save();
      expect(cubit.state.unconfirmed, isFalse);
      expect(cubit.state.result, isNotNull);
      expect({
        for (final r in requests('/rewards')) (r.data as Map)['client_uuid'],
      }, hasLength(1));
    });

    test('pressing twice saves once', () async {
      final cubit = await form([1]);
      cubit.setReason(cubit.budget.state.data!.reasons.first);
      await Future.wait([cubit.save(), cubit.save()]);
      expect(requests('/rewards'), hasLength(1));
    });
  });

  group('on screen', () {
    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    Future<void> show(WidgetTester tester, Widget screen) async {
      await during(tester, phone.engine.refresh);
      await pumpScreen(tester, screen);
      await settle(tester);
    }

    Future<void> students(WidgetTester tester) => show(
      tester,
      BlocProvider(
        create: (_) =>
            CircleStudentsCubit(repository: getIt(), circleId: 1)..load(),
        child: const StudentsTab(circleId: 1),
      ),
    );

    Future<void> open(WidgetTester tester, String action) async {
      await tester.tap(find.byTooltip('النقاط').first);
      await settle(tester);
      await tester.tap(find.text(action));
      await settle(tester);
    }

    FilledButton button(WidgetTester tester, String label) =>
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));

    testWidgets('the budget shows, and quick amounts stay in it', (
      tester,
    ) async {
      await students(tester);
      expect(find.text('رصيد سنة 2026 – 2027'), findsOneWidget);
      expect(find.text('المتبقي'), findsOneWidget);
      expect(find.text('180'), findsOneWidget);

      await open(tester, 'منح مكافأة');
      expect(find.widgetWithText(ChoiceChip, '5'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, '10'), findsNothing);
      expect(button(tester, 'منح نقطة واحدة').onPressed, isNull);

      await tester.tap(find.widgetWithText(ChoiceChip, '5'));
      await tester.tap(find.text('حسن السلوك'));
      await tester.pump();
      await tester.tap(find.text('منح 5 نقاط'));
      await settle(tester);
      expect(find.text('تم منح 5 نقاط لـ أنس الخطيب'), findsOneWidget);
      expect(find.text('منح مكافأة'), findsNothing);
      expect(find.text('22'), findsOneWidget, reason: 'the new budget');
      await stop(tester);
    });

    testWidgets('several students get the same together', (tester) async {
      await students(tester);
      await tester.tap(find.text('مكافأة عدة طلاب'));
      await tester.pump();
      expect(button(tester, 'اختر الطلاب').onPressed, isNull);
      for (final name in ['أنس الخطيب', 'عمر الحلبي']) {
        await tester.tap(find.text(name));
        await tester.pump();
      }
      await tester.tap(find.text('متابعة (2)'));
      await settle(tester);
      expect(find.text('طالبين'), findsOneWidget);
      expect(find.text('المجموع نقطتان من 30 متبقية'), findsOneWidget);
      await tester.tap(find.text('مسابقة'));
      await tester.pump();
      await tester.tap(find.text('منح نقطة واحدة لكل طالب'));
      await settle(tester);
      expect((requests('/rewards').single.data as Map)['items'], hasLength(2));
      expect(find.text('مكافأة عدة طلاب'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('no rewards when they are off, or not for this role', (
      tester,
    ) async {
      server['/reward-budget'] = (_) => FakeServer.json(200, {
        'data': {'enabled': true, 'can_grant': false, 'reason': 'دورك لا يسمح'},
      });
      await students(tester);
      expect(find.byType(RewardBudgetCard), findsNothing);
      expect(find.text('مكافأة عدة طلاب'), findsNothing);
      await tester.tap(find.byTooltip('النقاط').first);
      await settle(tester);
      expect(find.text('منح مكافأة'), findsNothing);
      expect(find.text('خصم نقاط'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('without the permissions there is no menu and no request', (
      tester,
    ) async {
      await during(
        tester,
        () => signIn(_access(rewards: false, deductions: false)),
      );
      await students(tester);
      expect(find.byTooltip('النقاط'), findsNothing);
      expect(requests('/reward-budget', 'GET'), isEmpty);
      await stop(tester);
    });

    testWidgets('a deduction is confirmed, then can be taken back', (
      tester,
    ) async {
      await students(tester);
      await open(tester, 'خصم نقاط');
      expect(find.text('الرصيد الحالي 180'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '99');
      await tester.pump();
      expect(find.text('بعد الخصم 170'), findsOneWidget, reason: 'at most 10');
      await tester.enterText(find.byType(TextField).first, '5');
      await tester.tap(find.text('سوء السلوك'));
      await tester.pump();
      await tester.tap(find.text('خصم 5 نقاط'));
      await settle(tester);
      expect(requests('/deductions'), isEmpty, reason: 'not confirmed yet');
      await tester.tap(find.widgetWithText(TextButton, 'خصم'));
      await settle(tester);
      expect((requests('/deductions').single.data as Map)['points'], 5);
      expect(find.textContaining('الرصيد الآن 175'), findsOneWidget);

      await tester.tap(find.text('تراجع عن الخصم'));
      await settle(tester);
      expect(requests('/deductions/11', 'DELETE'), hasLength(1));
      expect(find.text('تم التراجع. الرصيد الآن 180'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('the way back closes with its minutes', (tester) async {
      final undo = UndoDeductionCubit(
        service: getIt(),
        deductionId: 11,
        window: const Duration(minutes: 15),
      );
      await tester.pump(const Duration(minutes: 14));
      expect(undo.inTime, isTrue);
      await tester.pump(const Duration(minutes: 2));
      expect(undo.inTime, isFalse);
      await undo.close();
      await stop(tester);
    });

    testWidgets('a deduction needs a connection, and says so', (tester) async {
      await students(tester);
      phone.offline = true;
      await open(tester, 'خصم نقاط');
      expect(find.textContaining('يتطلب اتصالًا'), findsOneWidget);
      phone.offline = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await settle(tester);
      expect(find.text('الرصيد الحالي 180'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('everything fits a small phone with large text', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await students(tester);
      await open(tester, 'منح مكافأة');
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      await open(tester, 'خصم نقاط');
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      for (final screen in const [
        PointsLedgerPage(studentId: 1, studentName: 'عبد الرحمن الخطيب'),
        RewardGrantsPage(circleId: 1),
        StudentProfilePage(studentId: 1),
      ]) {
        await show(tester, screen);
        expect(tester.takeException(), isNull);
      }
      await stop(tester);
    });

    testWidgets('the ledger says how much, why and by whom', (tester) async {
      await show(
        tester,
        const PointsLedgerPage(studentId: 1, studentName: 'أنس'),
      );
      expect(find.text('+75'), findsOneWidget);
      expect(find.textContaining('بواسطة مدير المسجد'), findsOneWidget);
      expect(find.text('مشاركة في مسابقة المسجد'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('minus is red, and only an open deduction can be undone', (
      tester,
    ) async {
      PointEntry entry({required bool canUndo}) => PointEntry.fromJson({
        'id': 11,
        'date': '2026-12-24',
        'source_type_label': 'خصم من الأستاذ',
        'points': -5,
        'reason_label': 'سوء السلوك',
        'actor': {'name': 'أحمد'},
        'can_undo': canUndo,
      });
      expect(entry(canUndo: true).canUndo, isTrue);
      await pumpScreen(tester, PointEntryTile(entry: entry(canUndo: false)));
      final minus = tester.widget<Text>(find.text('-5'));
      expect(
        minus.style!.color,
        isNot(tester.widget<Text>(find.text('خصم من الأستاذ')).style!.color),
      );
      expect(find.text('السبب: سوء السلوك'), findsOneWidget);
      expect(find.text('تراجع عن الخصم'), findsNothing);
      await stop(tester);
    });

    testWidgets('a reward the management took back is marked', (tester) async {
      server['/rewards'] = (_) {
        final answer = fixture('reward_grants');
        ((answer['data'] as List).single as Map<String, dynamic>).addAll({
          'reversed': true,
          'reversal_reason': 'مُنحت بالخطأ',
        });
        return FakeServer.json(200, answer);
      };
      await show(tester, const RewardGrantsPage(circleId: 1));
      expect(find.text('ألغتها الإدارة: مُنحت بالخطأ'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('the profile shows the balance, rank and actions', (
      tester,
    ) async {
      await show(tester, const StudentProfilePage(studentId: 1));
      expect(find.text('الترتيب في الحلقة: 1'), findsOneWidget);
      expect(find.text('سجل النقاط'), findsOneWidget);
      expect(find.text('منح مكافأة'), findsOneWidget);
      await tester.tap(find.text('خصم نقاط'));
      await settle(tester);
      expect(find.text('الرصيد الحالي 180'), findsOneWidget);
      await stop(tester);
    });
  });
}
