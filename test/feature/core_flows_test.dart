import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/presentation/cubit/today_cubit.dart';
import 'package:masjid/feature/attendance/presentation/pages/attendance_session_page.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details_page.dart';
import 'package:masjid/feature/circles/presentation/pages/my_circles_page.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/presentation/pages/recitation_form_page.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recent_recitations.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/quran/page_range.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';

import '../support/harness.dart';
import '../support/offline.dart';
import '../support/screens.dart' show recordedAnswers;

/// The things a teacher does in every lesson, each in as few presses as it
/// takes (story 17).
void main() {
  late FakePhone phone;
  final opened = <String>[];

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
    opened.clear();
  });

  AttendanceRepository attendance() => getIt<AttendanceRepository>();

  Future<AttendanceSessionModel> begin(String date) async {
    final result = await attendance().start(circleId: 1, date: date);
    return (result as SessionStarted).session;
  }

  Future<void> stop(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    await during(tester, phone.dispose);
    await tester.pump();
  }

  /// [page], with every other screen standing in as its address.
  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(700, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(
          path: '/:rest(.*)',
          builder: (_, state) {
            opened.add(Uri.decodeFull('${state.uri}'));
            return const Scaffold();
          },
        ),
      ],
    );
    await tester.pumpWidget(
      ScreenUtilBootstrap.init(
        builder: (_, _) => MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (_, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
        ),
      ),
    );
    await settle(tester);
  }

  group('today on the home screen', () {
    testWidgets('attendance is one press away, and then says how it went', (
      tester,
    ) async {
      await show(tester, const MyCirclesPage());
      expect(find.text('درس اليوم 16:00، لم يؤخذ الحضور'), findsOneWidget);

      await tester.tap(find.text('أخذ الحضور'));
      await settle(tester);
      final draft = (await during(
        tester,
        () => attendance().local(1),
      ))!.singleWhere((s) => s.isDraft);
      expect(draft.date, '2026-12-24');
      expect(opened, [Routes.attendanceSessionPath(draft.localId)]);
      await stop(tester);
    });

    testWidgets('a draft is gone on with, a saved one is counted', (
      tester,
    ) async {
      final draft = await during(tester, () => begin('2026-12-24'));
      await show(tester, const MyCirclesPage());
      expect(find.text('متابعة الحضور'), findsOneWidget);
      expect(find.text('حضور اليوم لم يُحفظ بعد'), findsOneWidget);

      await during(
        tester,
        () => attendance().save(
          draft.copyWith(
            records: [
              for (final r in draft.records)
                r.withStatus(r.studentId == 1 ? 'absent' : 'late'),
            ],
          ),
          draft,
        ),
      );
      await settle(tester);
      expect(find.text('أُخذ حضور اليوم: 2 من 3'), findsOneWidget);
      expect(find.text('الحضور'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('a day without a lesson asks for no attendance', (
      tester,
    ) async {
      phone.clock = DateTime.utc(2026, 12, 25, 14);
      await show(tester, const MyCirclesPage());
      expect(find.text('حلقة النور'), findsOneWidget);
      expect(find.text('أخذ الحضور'), findsNothing);
      expect(find.textContaining('لم يؤخذ'), findsNothing);
      await stop(tester);
    });

    testWidgets('who may not take attendance is not asked to', (tester) async {
      await during(
        tester,
        () => signIn(
          const AccessContext(
            abilities: {'can_create_recitation': true},
            features: {'mobile_my_circles': true},
            cycleId: 2,
            circlesCount: 1,
          ),
        ),
      );
      await show(tester, const MyCirclesPage());
      expect(find.text('أخذ الحضور'), findsNothing);
      await tester.tap(find.text('تسميع'));
      await settle(tester);
      expect(opened, ['/my-circles/1?tab=students']);
      await stop(tester);
    });

    test('a new day begins while the app is open', () async {
      await phone.engine.refresh();
      final cubit = TodayCubit(repository: attendance());
      await cubit.watch();
      await begin('2026-12-24');
      await pumpEventQueue();
      expect(cubit.state.byCircle.keys, [1]);

      phone.clock = DateTime.utc(2026, 12, 25, 14);
      await cubit.watch();
      await pumpEventQueue();
      expect(cubit.state.byCircle, isEmpty);
      await cubit.close();
      await phone.dispose();
    });

    test('two presses open one session', () async {
      final cubit = TodayCubit(repository: attendance());
      await cubit.watch();
      final results = <NewSession>[];
      final sub = cubit.stream.listen((s) {
        if (s.opened case final opened?) results.add(opened);
      });
      await Future.wait([cubit.open(1), cubit.open(1)]);
      await pumpEventQueue();
      expect(results, [isA<SessionStarted>()]);
      await sub.cancel();
      await cubit.close();
      await phone.dispose();
    });
  });

  test('every weekday finds its lesson', () {
    const days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    // 21 December 2026 is a Monday.
    for (final (i, day) in days.indexed) {
      final lesson = Lesson(day: day, start: '16:00:00');
      expect(lesson.isOn(DateTime(2026, 12, 21 + i)), isTrue, reason: day);
      expect(lesson.isOn(DateTime(2026, 12, 22 + i)), isFalse, reason: day);
      expect(lesson.time, '16:00');
    }
  });

  group('T3: everyone present', () {
    testWidgets('marks all, counts them, and can be taken back', (
      tester,
    ) async {
      final draft = await during(tester, () => begin('2026-12-24'));
      await during(
        tester,
        () => attendance().keepDraftMarks(draft.localId, {2: 'excused'}),
      );
      await show(tester, AttendanceSessionPage(localId: draft.localId));
      Future<Map<int, String>> kept() async {
        final sessions = await during(tester, () => attendance().local(1));
        final mine = sessions!.singleWhere((s) => s.localId == draft.localId);
        return {for (final r in mine.records) r.studentId: r.status};
      }

      await tester.tap(find.text('الكل حاضر'));
      await settle(tester);
      expect(find.text('حاضر: 3'), findsOneWidget);
      expect(await kept(), {1: 'present', 2: 'present', 3: 'present'});

      await tester.tap(find.text('تراجع'));
      await settle(tester);
      expect(await kept(), {1: 'absent', 2: 'excused', 3: 'absent'});
      await stop(tester);
    });

    testWidgets('is not offered to who may only look', (tester) async {
      final draft = await during(tester, () => begin('2026-12-24'));
      await during(
        tester,
        () => signIn(
          const AccessContext(
            abilities: {'can_view_attendance': true},
            features: {'mobile_attendance': true},
            cycleId: 2,
          ),
        ),
      );
      await show(tester, AttendanceSessionPage(localId: draft.localId));
      expect(find.text('الكل حاضر'), findsNothing);
      await tester.tap(find.text('حاضر').first);
      await settle(tester);
      final session = (await during(
        tester,
        () => attendance().local(1),
      ))!.firstWhere((s) => s.localId == draft.localId);
      expect(session.countOf('present'), 0);
      expect(session.sync, SyncMark.synced);
      await stop(tester);
    });
  });

  testWidgets('T4: pressing a student recites, the card opens the profile', (
    tester,
  ) async {
    const page = CircleDetailsPage(
      circleId: 1,
      circleName: 'النور',
      initialTab: CircleTab.students,
    );
    await show(tester, page);
    await tester.tap(find.text('أنس الخطيب'));
    await settle(tester);
    expect(opened.last, Routes.recitationForm);

    await show(tester, page);
    await tester.tap(find.byTooltip('ملف الطالب').first);
    await settle(tester);
    expect(opened.last, Routes.studentProfilePath(1));
    await stop(tester);
  });

  group('the recitation form', () {
    const args = RecitationFormArgs(
      studentId: 1,
      studentName: 'أنس الخطيب',
      circleId: 1,
      cycleId: 2,
    );

    testWidgets('shows the last recitations and goes on from them', (
      tester,
    ) async {
      phone.answer = recordedAnswers;
      await during(tester, phone.engine.refresh);
      await show(tester, const RecitationFormPage(args: args));
      expect(find.textContaining('من صفحة 4 إلى 5'), findsOneWidget);
      expect(find.widgetWithText(TextField, '6'), findsNWidgets(2));
      expect(find.text('متابعة من صفحة 6'), findsNothing);

      // Gone somewhere else, one press leads back.
      await tester.enterText(find.widgetWithText(TextField, '6').last, '9');
      await tester.pump();
      await tester.tap(find.text('متابعة من صفحة 6'));
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      expect(find.widgetWithText(TextField, '6'), findsNWidgets(2));
      await stop(tester);
    });

    testWidgets('is complete without them', (tester) async {
      phone.offline = true;
      await show(tester, const RecitationFormPage(args: args));
      expect(find.textContaining('آخر تسميع'), findsNothing);
      expect(find.text('حفظ التسميع'), findsOneWidget);
      await stop(tester);
    });

    RecitationModel last(PageRange? pages, {String rating = 'good'}) =>
        RecitationModel(
          localId: 'x',
          serverId: 1,
          circleId: 1,
          studentId: 1,
          recitationType: pages == null ? 'surah' : 'pages',
          rating: rating,
          recitedAt: '2026-12-24',
          pages: pages,
        );

    for (final (name, model, next) in [
      ('the next page', last(PageRange(4, 5)), PageRange(6, 6)),
      (
        'the half that is left',
        last(PageRange(581, 582, toHalf: PageHalf.first)),
        PageRange(582, 582, fromHalf: PageHalf.second),
      ),
      (
        'the same pages after failing',
        last(PageRange(4, 5), rating: 'failed'),
        PageRange(4, 5),
      ),
      ('nothing at the end of the mushaf', last(PageRange(604, 604)), null),
      ('nothing after a surah', last(null), null),
    ]) {
      test('goes on with $name', () => expect(nextPages(model), next));
    }
  });
}
