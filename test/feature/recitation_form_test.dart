import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/feature/recitation_form/data/models/surah_model.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_cubit.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid/feature/recitation_form/presentation/pages/recitation_form_page.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/half_page_control.dart';
import 'package:masjid/shared/quran/page_range.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/counter_field.dart';

import '../support/harness.dart';
import '../support/offline.dart';

const _filter = RecitationsFilter.student(1);
const _args = RecitationFormArgs(
  studentId: 1,
  studentName: 'أنس الخطيب',
  circleId: 1,
  cycleId: 2,
);
const _fatiha = SurahModel(
  id: 1,
  nameAr: 'الفاتحة',
  revelationType: 'meccan',
  versesCount: 7,
  startPage: 1,
  endPage: 1,
);

void main() {
  late FakePhone phone;
  RecitationsRepository repository() => getIt<RecitationsRepository>();

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
  });

  Future<void> submit(RecitationFormCubit cubit) =>
      cubit.submit(recitedAt: '2026-12-24');

  RecitationFormCubit form([RecitationFormArgs args = _args]) =>
      RecitationFormCubit(repository: repository(), args: args);

  RecitationFormCubit filled() => form()
    ..updatePages(PageRange(6, 7))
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
        (s.pages, s.rating),
        (PageRange(6, 7), RecitationRating.excellent),
      );
      expect(s.canSubmit, isTrue);
      expect(await phone.ops(), isEmpty);

      cubit.selectRating(RecitationRating.good);
      expect(cubit.state.fieldErrors, isNotEmpty);
      cubit.updatePages(PageRange(6, 8));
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
      expect(mine.pages, PageRange(6, 7));
      expect(mine.studentName, 'أنس الخطيب');
      expect(await repository().withUnsent([], _filter), hasLength(1));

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

      final correction = form(
        RecitationFormArgs.correct(
          RecitationInput.fromJson(refused.payload),
          studentName: 'أنس الخطيب',
          replaces: refused.entityId,
        ),
      );
      await correction.start(surahs: () async => []);
      expect(correction.state.pages, PageRange(6, 7));

      await submit(correction);
      expect(correction.state.fieldErrors, isNotEmpty);
      expect(
        (await phone.ops()).single.entityId,
        refused.entityId,
        reason: 'refused again: the first one is still there',
      );

      phone.answer = FakePhone.applyAll;
      correction.updatePages(PageRange(6, 9));
      await submit(correction);
      final left = (await phone.ops()).single;
      expect(left.state, OpState.applied);
      expect(left.entityId, isNot(refused.entityId));
      await first.close();
      await correction.close();
    });

    Future<Map<String, dynamic>> sentWith(
      void Function(RecitationFormCubit cubit) fill,
    ) async {
      final cubit = form()..selectRating(RecitationRating.good);
      fill(cubit);
      await submit(cubit);
      await cubit.close();
      return phone.sent.last.single['payload'] as Map<String, dynamic>;
    }

    test('T3: halves are sent only when they are set', () async {
      final whole = await sentWith((c) => c.updatePages(PageRange(570, 571)));
      expect(whole.keys.where((k) => k.endsWith('_half')), isEmpty);

      final half = await sentWith(
        (c) => c.updatePages(PageRange(570, 570).withOnlyHalf(PageHalf.first)),
      );
      expect((half['from_half'], half['to_half']), (null, 'first'));
      expect((half['from_page'], half['to_page']), (570, 570));
    });

    test('ayahs are sent with their surah', () async {
      final payload = await sentWith(
        (c) => c
          ..changeTab(RecitationFormTab.ayahs)
          ..selectSurah(_fatiha)
          ..updateAyahs(from: 2, to: 5),
      );
      expect(payload, containsPair('recitation_type', 'ayah_range'));
      expect(
        (payload['surah_id'], payload['from_ayah'], payload['to_ayah']),
        (1, 2, 5),
      );
      expect(payload.containsKey('from_page'), isFalse);
    });

    test('what is not complete cannot be saved', () async {
      final cubit = form()..updatePages(PageRange(7, 6));
      expect(cubit.state.canSubmit, isFalse, reason: 'no rating');
      cubit.selectRating(RecitationRating.good);
      expect(cubit.state.canSubmit, isFalse, reason: 'pages backwards');
      cubit.changeTab(RecitationFormTab.ayahs);
      expect(cubit.state.canSubmit, isFalse, reason: 'no surah');
      cubit
        ..selectSurah(_fatiha)
        ..updateAyahs(from: 5, to: 2);
      expect(cubit.state.canSubmit, isFalse, reason: 'ayahs backwards');
      cubit.updateAyahs(to: 6);
      expect(cubit.state.canSubmit, isTrue);
      await cubit.close();
    });

    test('starts after the last recitation, unless pages were chosen', () {
      final next = PageRange(6, 6);
      expect((form()..suggestPages(next)).state.pages, next);
      final chosen = form()..updatePages(PageRange(20, 21));
      expect((chosen..suggestPages(next)).state.pages, PageRange(20, 21));
      final verses = form()..changeTab(RecitationFormTab.ayahs);
      expect((verses..suggestPages(next)).state.pages, PageRange(1, 1));
    });

    test('every kind of recitation comes back as it was', () async {
      final parts = <RecitedPart>[
        RecitedPages(PageRange(570, 572, fromHalf: PageHalf.second)),
        const RecitedSurah(1),
        const RecitedAyahs(1, 2, 5),
      ];
      for (final part in parts) {
        final input = RecitationInput(
          cycleId: 2,
          circleId: 1,
          studentId: 1,
          part: part,
          rating: 'good',
          recitedAt: '2026-12-24',
        );
        final cubit = form(
          RecitationFormArgs.correct(input, studentName: '', replaces: 'x'),
        );
        await cubit.start(surahs: () async => [_fatiha]);
        expect(cubit.state.part?.toJson(), part.toJson());
        expect(cubit.state.rating, RecitationRating.good);
        await cubit.close();
      }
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
              builder: (_) => const RecitationFormPage(args: _args),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('إضافة ملاحظة'));
      await tester.tap(find.text('إضافة ملاحظة'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).last, 'أحسنت');
      await tester.ensureVisible(find.text('ممتاز'));
      await tester.tap(find.text('ممتاز'));
      await tester.pump();
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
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

    testWidgets('T5: halves are offered in juz 29 and 30 only', (tester) async {
      await open(tester);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(CounterField),
        matching: find.byType(TextField),
      );
      expect(find.byType(HalfPageControl), findsNothing);

      // One page, one question.
      await tester.enterText(fields.first, '570');
      await tester.pump();
      expect(find.byType(HalfPageControl), findsOneWidget);
      await tester.tap(find.text('النصف الأول'));
      await tester.pump();
      expect(find.text('المقدار: نصف صفحة'), findsOneWidget);

      // Two pages: where to start, and where to stop.
      await tester.enterText(fields.last, '572');
      await tester.pump();
      expect(find.byType(HalfPageControl), findsNWidgets(2));
      expect(find.text('المقدار: صفحتان ونصف'), findsOneWidget);

      await tester.enterText(fields.last, '3');
      await tester.pump();
      expect(find.text('صفحة النهاية قبل صفحة البداية'), findsOneWidget);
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
