import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_cubit.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid/feature/recitation_form/presentation/pages/recitation_form_page.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_confirm_button.dart';

import '../support/harness.dart';
import '../support/offline.dart';

const _filter = RecitationsFilter.student(1);

void main() {
  late FakePhone phone;
  RecitationsRepository repository() => getIt<RecitationsRepository>();

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
  });

  Future<void> submit(RecitationFormCubit cubit) => cubit.submit(
    cycleId: 2,
    circleId: 1,
    studentId: 1,
    recitedAt: '2026-12-24',
    studentName: 'أنس الخطيب',
  );

  RecitationFormCubit filled({String? replaces}) =>
      RecitationFormCubit(repository: repository(), replaces: replaces)
        ..updateToPage(7)
        ..updateFromPage(6)
        ..selectRating(RecitationRating.excellent);

  Future<ResponseBody> refuse(RequestOptions request) async =>
      FakePhone.replay(request, 'sync_overlap');

  group('saving', () {
    tearDown(() => phone.dispose());

    test('the request matches what the server expects', () async {
      final cubit = filled();
      await submit(cubit);
      expect(cubit.state.outcome, isA<SaveApplied>());
      final op = phone.sent.single.single;
      expect(op['type'], 'recitation.create');
      final payload = {...op['payload'] as Map}..remove('client_uuid');
      expect(payload, {
        'cycle_id': 2,
        'circle_id': 1,
        'student_id': 1,
        'recitation_type': 'pages',
        'from_page': 6,
        'to_page': 7,
        'rating': 'excellent',
        'recited_at': '2026-12-24',
      });
      await cubit.close();
    });

    test('a refusal shows the field error and keeps every input', () async {
      phone.answer = refuse;
      final cubit = filled();
      await submit(cubit);
      final s = cubit.state;
      expect(s.fieldErrors.keys, ['from_page']);
      expect(
        (s.fromPage, s.toPage, s.rating),
        (6, 7, RecitationRating.excellent),
      );
      expect(s.canSubmit, isTrue);
      expect(await phone.ops(), isEmpty);

      cubit.selectRating(RecitationRating.good);
      expect(cubit.state.fieldErrors, isNotEmpty);
      cubit.updateToPage(8);
      expect(cubit.state.fieldErrors, isEmpty);
      await cubit.close();
    });

    test('pressing save twice saves once', () async {
      final cubit = filled();
      await Future.wait([submit(cubit), submit(cubit)]);
      expect(await phone.ops(), hasLength(1));
      await cubit.close();
    });

    test('closing the form while saving does not break or lose it', () async {
      final cubit = filled();
      final saving = submit(cubit);
      await cubit.close();
      await saving;
      expect((await phone.ops()).single.state, OpState.applied);
    });

    test('T8: offline it is in the lists at once, marked as waiting', () async {
      await phone.engine.refresh();
      phone.offline = true;
      final cubit = filled();
      await submit(cubit);
      expect(cubit.state.outcome, isA<SaveQueued>());

      final list = (await repository().local(_filter))!;
      final mine = list.singleWhere((r) => r.sync == SyncMark.waiting);
      expect((mine.fromPage, mine.toPage), (6, 7));
      expect(mine.studentName, 'أنس الخطيب');
      expect((await repository().withUnsent([], _filter)).single.fromPage, 6);

      phone.offline = false;
      await phone.engine.sync();
      expect(await repository().withUnsent([], _filter), isEmpty);
      await cubit.close();
    });

    test('a correction takes the refused one\'s place', () async {
      phone.offline = true;
      final first = filled();
      await submit(first);
      phone
        ..offline = false
        ..answer = refuse;
      await phone.engine.sync();
      final refused = (await phone.ops()).single;
      expect(refused.state, OpState.rejected);

      final correction = RecitationFormCubit(
        repository: repository(),
        replaces: refused.entityId,
      );
      await correction.startFrom(
        RecitationInput.fromJson(refused.payload),
        surahs: () async => [],
      );
      expect((correction.state.fromPage, correction.state.toPage), (6, 7));

      await submit(correction);
      expect(correction.state.fieldErrors, isNotEmpty);
      expect(
        (await phone.ops()).single.entityId,
        refused.entityId,
        reason: 'refused again: the first one is still there',
      );

      phone.answer = FakePhone.applyAll;
      correction.updateToPage(9);
      await submit(correction);
      final left = (await phone.ops()).single;
      expect(left.state, OpState.applied);
      expect(left.entityId, isNot(refused.entityId));
      await first.close();
      await correction.close();
    });

    test('a refused surah comes back with its name', () async {
      final cubit = RecitationFormCubit(repository: repository());
      await cubit.startFrom(
        const RecitationInput(
          cycleId: 2,
          circleId: 1,
          studentId: 1,
          recitationType: 'surah',
          rating: 'good',
          recitedAt: '2026-12-24',
          surahId: 1,
        ),
        surahs: () async => const [
          SurahModel(
            id: 1,
            nameAr: 'الفاتحة',
            revelationType: 'meccan',
            versesCount: 7,
            startPage: 1,
            endPage: 1,
          ),
        ],
      );
      expect(cubit.state.selectedTab, RecitationFormTab.surah);
      expect(cubit.state.selectedSurah?.nameAr, 'الفاتحة');
      expect(cubit.state.rating, RecitationRating.good);
      await cubit.close();
    });
  });

  group('screen', () {
    Future<void> open(WidgetTester tester) => pumpScreen(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const RecitationFormPage(
                studentId: 1,
                studentName: 'أنس',
                circleId: 1,
                cycleId: 2,
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'أحسنت');
      await tester.ensureVisible(find.text('ممتاز'));
      await tester.tap(find.text('ممتاز'));
      await tester.pump();
      await tester.ensureVisible(find.byType(RecitationConfirmButton));
      await tester.tap(find.byType(RecitationConfirmButton));
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10)); // toast and patience
      await during(tester, phone.dispose);
      await tester.pump();
    }

    testWidgets('shows the error under the page field', (tester) async {
      phone.answer = refuse;
      await open(tester);
      await save(tester);
      final error = find.textContaining('تم تسجيله مسبقا');
      expect(error, findsOneWidget);
      expect(find.text('أحسنت'), findsOneWidget);
      double top(Finder f) => tester.getTopLeft(f).dy;
      expect(top(error), greaterThan(top(find.text('من صفحة'))));
      expect(top(error), lessThan(top(find.text('إلى صفحة'))));
      await stop(tester);
    });

    testWidgets('offline it closes and says where the save is', (tester) async {
      phone.offline = true;
      await open(tester);
      await save(tester);
      expect(find.byType(RecitationFormPage), findsNothing);
      expect(find.textContaining('حُفظ على الجهاز'), findsOneWidget);
      await stop(tester);
    });
  });
}
