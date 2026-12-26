import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid/core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid/core/design_app/theme/app_theme.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/widgets/app_button.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/circles/presentation/pages/helper_circle_page.dart';
import 'package:masjid/feature/circles/presentation/pages/my_circles_page.dart';
import 'package:masjid/feature/recitation/data/student_lookup_repository.dart';
import 'package:masjid/feature/recitation/presentation/pages/recitation_page.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/routing/routes.dart';

import '../support/harness.dart';
import '../support/offline.dart';

/// The server's answer for a student of circle 3.
Map<String, dynamic> _bilal() => {
  'data': {
    'student': {
      'id': 5,
      'full_name': 'بلال النجار',
      'public_code': 'STU-BILA0005',
      'status': 'active',
    },
    'circle': {'id': 3, 'name': 'حلقة التقوى', 'status': 'active'},
    'cycle': {'id': 2, 'name': 'الدورة الشتوية 2026', 'status': 'active'},
    'total_points': null,
  },
  'status': true,
};

void main() {
  late FakePhone phone;

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
  });

  Future<ResponseBody> Function(RequestOptions) lookupAnswers(
    ResponseBody Function() answer, {
    Future<ResponseBody> Function(RequestOptions) others = FakePhone.applyAll,
  }) =>
      (request) async =>
          request.path.endsWith('/lookup') ? answer() : others(request);

  group('whom the user may recite', () {
    tearDown(() => phone.dispose());

    Future<FoundStudent> find() async {
      final found = await getIt<StudentLookupRepository>().byCode(
        'STU-BILA0005',
      );
      return found.getOrElse(() => fail('$found'));
    }

    test('not a student of another circle', () async {
      phone.answer = lookupAnswers(() => FakeServer.json(200, _bilal()));
      await phone.engine.refresh();
      final student = await find();
      expect((student.canRecite, student.circleName), (false, 'حلقة التقوى'));
    });

    test('a student of a circle they help in, online and offline', () async {
      phone.answer = lookupAnswers(
        () => FakeServer.json(200, _bilal()),
        others: FakePhone.withHelpedCircle,
      );
      await phone.engine.refresh();
      expect((await find()).canRecite, isTrue);
      phone.offline = true;
      final student = await find();
      expect((student.canRecite, student.circleId), (true, 3));
    });

    test('a help granted after the last copy counts at once', () async {
      phone.answer = lookupAnswers(() => FakeServer.json(200, _bilal()));
      await phone.engine.refresh();
      phone.answer = lookupAnswers(
        () => FakeServer.json(200, _bilal()),
        others: FakePhone.withHelpedCircle,
      );
      expect((await find()).canRecite, isTrue);
    });

    test('anyone, for an examiner', () async {
      await signIn(examinerAccess);
      phone.answer = lookupAnswers(() => FakeServer.json(200, _bilal()));
      await phone.engine.refresh();
      expect((await find()).canRecite, isTrue);
    });

    test('helped circles come last and are marked', () async {
      phone.answer = FakePhone.withHelpedCircle;
      await phone.engine.refresh();
      final circles = await getIt<CirclesRepository>().watchCircles().first;
      expect(
        [for (final c in circles!) (c.name, c.isHelper, c.studentsCount)],
        [('حلقة النور', false, 3), ('حلقة التقوى', true, 1)],
      );
    });
  });

  group('screens', () {
    Object? opened;

    Future<void> show(WidgetTester tester, Widget page) async {
      opened = null;
      tester.view.physicalSize = const Size(440, 956);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => page),
          GoRoute(
            path: Routes.recitationForm,
            builder: (_, state) {
              opened = state.extra;
              return const Text('form');
            },
          ),
          GoRoute(
            path: Routes.helperCircle,
            builder: (_, state) => HelperCirclePage(
              circleId: int.parse(state.pathParameters['circleId']!),
              circleName: state.extra! as String,
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        ScreenUtilBootstrap.init(
          builder: (_, _) =>
              MaterialApp.router(theme: AppTheme.light, routerConfig: router),
        ),
      );
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    Future<void> enterCode(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField), 'STU-BILA0005');
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
      await settle(tester);
    }

    for (final (code, status, badge) in [
      ('student_inactive', 'inactive', 'غير نشط'),
      ('student_archived', 'archived', 'مؤرشف'),
    ]) {
      testWidgets('T1: $code says why and opens nothing', (tester) async {
        phone.answer = lookupAnswers(
          () => FakeServer.error(
            422,
            'راجع الإدارة.',
            code: code,
            data: {'status': status},
          ),
        );
        await show(tester, const RecitationPage());
        await enterCode(tester);
        expect(find.text('لا يمكن المتابعة'), findsOneWidget);
        expect(find.text(badge), findsOneWidget);
        expect(find.text('راجع الإدارة.'), findsOneWidget);
        expect(opened, isNull);
        await stop(tester);
      });
    }

    testWidgets('a student of another circle is named, without a form', (
      tester,
    ) async {
      phone.answer = lookupAnswers(() => FakeServer.json(200, _bilal()));
      await during(tester, phone.engine.refresh);
      await show(tester, const RecitationPage());
      await enterCode(tester);
      expect(find.text('بلال النجار'), findsOneWidget);
      expect(find.textContaining('حلقة التقوى'), findsOneWidget);
      expect(opened, isNull);
      await stop(tester);
    });

    testWidgets('no answer offers to try again', (tester) async {
      phone.offline = true;
      await show(tester, const RecitationPage());
      await enterCode(tester);
      expect(find.text('لا يمكن المتابعة'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('a helped circle offers reciting and nothing else', (
      tester,
    ) async {
      phone.answer = FakePhone.withHelpedCircle;
      await show(tester, const MyCirclesPage());
      expect(find.text('حلقات أساعد فيها'), findsOneWidget);
      await tester.ensureVisible(find.text('تسميع').last);
      await tester.tap(find.text('تسميع').last);
      await settle(tester);
      expect(find.byType(HelperCirclePage), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);

      expect(find.byTooltip('ملف الطالب'), findsNothing);
      await tester.tap(find.text('بلال النجار'));
      await settle(tester);
      final args = opened! as RecitationFormArgs;
      expect((args.studentId, args.circleId, args.cycleId), (5, 3, 2));
      await stop(tester);
    });
  });
}
