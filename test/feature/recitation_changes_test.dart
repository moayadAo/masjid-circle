import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:masjid/feature/recitation/data/recitations_repository.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/feature/recitation/widgets/recitation_actions.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_input.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/quran/page_range.dart';

import '../support/harness.dart';
import '../support/offline.dart';

const _circle = RecitationsFilter.circle(1);

RecitationInput _input({RecitedPart? part, String? notes}) => RecitationInput(
  cycleId: 2,
  circleId: 1,
  studentId: 1,
  part: part ?? RecitedPages(PageRange(10, 11)),
  rating: 'good',
  recitedAt: '2026-12-23',
  notes: notes,
);

void main() {
  late FakePhone phone;
  RecitationsRepository repository() => getIt<RecitationsRepository>();

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    phone = FakePhone()..install();
    await phone.engine.refresh();
  });
  tearDown(() => phone.dispose());

  Future<List<RecitationModel>> list() async =>
      (await repository().local(_circle))!;

  /// The recitation with server id 1, recorded by the user.
  Future<RecitationModel> mine() async =>
      (await list()).singleWhere((r) => r.serverId == 1);

  Map<String, dynamic> lastSent() =>
      phone.sent.last.last['payload'] as Map<String, dynamic>;

  Future<ResponseBody> refuse(RequestOptions request) async =>
      FakePhone.replay(request, 'sync_overlap');

  /// Applies every op and answers with its new version, as the server does.
  Future<ResponseBody> applyWithVersion(RequestOptions request) async {
    if (!request.path.endsWith('/sync')) return FakePhone.applyAll(request);
    return FakePhone.syncAnswer([
      for (final op in ((request.data as Map)['ops'] as List).cast<Map>())
        {
          'op_id': op['op_id'],
          'status': 'applied',
          'server_id': 1,
          'server_state': {
            ...op['payload'] as Map<String, dynamic>,
            'id': 1,
            'updated_at': '2026-12-24T16:00:00+00:00',
          },
        },
    ]);
  }

  group('editing', () {
    test('sends the version it saw and every field', () async {
      final before = await mine();
      final outcome = await repository().update(
        before.ref,
        _input(part: const RecitedSurah(1)),
      );
      expect(outcome, isA<SaveApplied>());
      expect(phone.sent.last.single['type'], 'recitation.update');
      expect(lastSent(), {
        'id': 1,
        'base_updated_at': before.updatedAt,
        'cycle_id': 2,
        'circle_id': 1,
        'student_id': 1,
        'recitation_type': 'surah',
        'surah_id': 1,
        'from_page': null,
        'from_half': null,
        'to_page': null,
        'to_half': null,
        'from_ayah': null,
        'to_ayah': null,
        'rating': 'good',
        'recited_at': '2026-12-23',
        'notes': null,
      });
    });

    test('offline it shows at once and keeps who recorded it', () async {
      phone.offline = true;
      await repository().update((await mine()).ref, _input());
      final edited = await mine();
      expect(edited.pages, PageRange(10, 11));
      expect(edited.sync, SyncMark.waiting);
      expect(edited.teacherId, 2);
    });

    test('a refused edit brings the old values back', () async {
      final before = await mine();
      phone.answer = refuse;
      final outcome = await repository().update(before.ref, _input());
      expect(outcome, isA<SaveRefused>());
      final after = await mine();
      expect((after.pages, after.sync), (before.pages, SyncMark.synced));
      expect(await phone.ops(), isEmpty);
    });

    test('of one the server does not have yet follows its creation', () async {
      phone.offline = true;
      const uuid = '5b0c3f7e-0000-4000-8000-00000000000a';
      await repository().create(_input(), clientUuid: uuid);
      final waiting = (await list()).singleWhere((r) => r.localId == uuid);
      await repository().update(
        waiting.ref,
        _input(part: RecitedPages(PageRange(20, 20))),
      );
      expect(
        (await list()).singleWhere((r) => r.localId == uuid).pages,
        PageRange(20, 20),
      );

      phone.offline = false;
      await phone.engine.sync();
      expect(
        [for (final op in phone.sent.last) op['type']],
        ['recitation.create', 'recitation.update'],
      );
      expect(lastSent()['client_uuid'], uuid);
      expect(lastSent().containsKey('id'), isFalse);
    });

    test('twice in a row is not a conflict with oneself', () async {
      phone.offline = true;
      final ref = (await mine()).ref;
      await repository().update(ref, _input());
      phone
        ..offline = false
        ..answer = (request) async {
          // The second edit is made while the first is being sent.
          if (request.path.endsWith('/sync') &&
              (await phone.ops()).length < 2) {
            await phone.db
                .into(phone.db.outbox)
                .insert(
                  (await phone.ops()).single
                      .toCompanion(false)
                      .copyWith(
                        seq: const Value.absent(),
                        opId: const Value('second'),
                        state: const Value(OpState.pending),
                      ),
                );
          }
          return applyWithVersion(request);
        };
      await phone.engine.sync();
      expect(phone.sent.last.single['op_id'], 'second');
      expect(lastSent()['base_updated_at'], '2026-12-24T16:00:00+00:00');
      expect((await mine()).teacherId, 2, reason: 'the answer leaves it out');
    });

    test('a corrected edit replaces the refused one', () async {
      phone.offline = true;
      final ref = (await mine()).ref;
      await repository().update(ref, _input());
      phone
        ..offline = false
        ..answer = refuse;
      await phone.engine.sync();
      final refused = (await phone.ops()).single;
      expect((await mine()).sync, SyncMark.refused);

      phone.answer = applyWithVersion;
      await repository().update(
        RecitationRef.fromPayload(refused.entityId, refused.payload),
        _input(part: RecitedPages(PageRange(12, 12))),
      );
      expect((await phone.ops()).single.state, OpState.applied);
      expect(lastSent()['id'], 1);
      expect((await mine()).sync, SyncMark.synced);
    });
  });

  group('deleting', () {
    test('takes it out of the lists, also of the server\'s answer', () async {
      phone.offline = true;
      final gone = await mine();
      final before = await list();
      expect(await repository().delete(gone), isA<SaveQueued>());
      expect(await list(), hasLength(before.length - 1));
      final shown = await repository().withUnsent(before, _circle);
      expect(shown.map((r) => r.serverId), isNot(contains(1)));

      phone.offline = false;
      await phone.engine.sync();
      expect(lastSent(), {'id': 1, 'base_updated_at': gone.updatedAt});
      expect(await list(), hasLength(before.length - 1));
    });

    test('refused, it stays', () async {
      phone.answer = refuse;
      expect(await repository().delete(await mine()), isA<SaveRefused>());
      expect((await mine()).sync, SyncMark.synced);
      expect(await phone.ops(), isEmpty);
    });
  });

  group('who may change one', () {
    RecitationModel by({int teacher = 9, int circle = 1, int cycle = 2}) =>
        RecitationModel.fromJson({
          'id': 50,
          'cycle_id': cycle,
          'circle_id': circle,
          'student_id': 1,
          'teacher_id': teacher,
        });

    test('whoever recorded it, and the teachers of its circle', () async {
      final cubit = RecitationsCubit.circle(
        repository: repository(),
        circleId: 1,
      );
      await cubit.load();
      expect(cubit.mayChange(by()), isTrue, reason: 'their circle');
      expect(cubit.mayChange(by(teacher: 2, circle: 7)), isTrue);
      expect(cubit.mayChange(by(circle: 7)), isFalse);
      expect(
        cubit.mayChange(by(teacher: 2, cycle: 1)),
        isFalse,
        reason: 'closed cycle',
      );
      await cubit.close();
    });
  });

  group('the menu on a card', () {
    Future<void> show(WidgetTester tester, RecitationModel recitation) async {
      final cubit = RecitationsCubit.circle(
        repository: repository(),
        circleId: 1,
      );
      addTearDown(cubit.close);
      await during(tester, cubit.load);
      await pumpScreen(
        tester,
        RecitationActions(recitation: recitation, cubit: cubit),
      );
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
    }

    testWidgets('is hidden without the permission', (tester) async {
      await show(tester, (await during(tester, mine)));
      expect(find.byTooltip('خيارات التسميع'), findsNothing);
      await stop(tester);
    });

    testWidgets('deletes only after a yes', (tester) async {
      await during(
        tester,
        () => signIn(
          AccessContext(
            abilities: const {'can_delete_recitation': true},
            features: teacherAccess.features,
            cycleId: 2,
          ),
        ),
      );
      await show(tester, (await during(tester, mine)));
      await tester.tap(find.byTooltip('خيارات التسميع'));
      await settle(tester);
      expect(find.text('تعديل'), findsNothing);
      await tester.tap(find.text('حذف'));
      await settle(tester);
      expect(phone.sent, isEmpty);
      await tester.tap(find.text('حذف').last);
      await settle(tester);
      expect(phone.sent.single.single['type'], 'recitation.delete');
      await stop(tester);
    });
  });
}
