import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/sync_op.dart';

import '../../support/harness.dart';
import '../../support/offline.dart';

NewOp _recitation(String id) => NewOp(
  type: OpType.recitationCreate,
  entityId: id,
  payload: {'client_uuid': id, 'student_id': 1},
);

RecitationsCompanion _row(String id) => RecitationsCompanion.insert(
  localId: id,
  circleId: 1,
  studentId: 1,
  recitedAt: '2026-12-24',
  data: const {'rating': 'good'},
);

void main() {
  late FakePhone phone;

  setUp(() async {
    useFakeSession();
    await signIn();
    phone = FakePhone();
  });
  tearDown(() => phone.dispose());

  Future<SaveOutcome> save(String id) => phone.engine.save(
    [_recitation(id)],
    write: (db) => db.into(db.recitations).insert(_row(id)),
    undo: (db) =>
        (db.delete(db.recitations)..where((r) => r.localId.equals(id))).go(),
  );
  Future<List<OutboxOp>> ops() => phone.db.select(phone.db.outbox).get();
  Future<List<LocalRecitation>> rows() =>
      phone.db.select(phone.db.recitations).get();

  test(
    'T1: the record and its save are stored together or not at all',
    () async {
      phone.offline = true;
      await save('a');
      expect((await rows()).single.localId, 'a');
      expect((await ops()).single.entityId, 'a');

      await expectLater(
        phone.engine.save(
          [_recitation('b')],
          write: (db) async {
            await db.into(db.recitations).insert(_row('b'));
            throw StateError('disk');
          },
          undo: (_) async {},
        ),
        throwsStateError,
      );
      expect(await rows(), hasLength(1));
      expect(await ops(), hasLength(1));
    },
  );

  test('T2: every kind of answer ends in the right place', () async {
    phone.offline = true;
    for (final id in ['a', 'b', 'c']) {
      await save(id);
    }
    phone
      ..offline = false
      ..answer = (request) async {
        final ids = [
          for (final op in (request.data as Map)['ops'] as List)
            (op as Map)['op_id'],
        ];
        return FakePhone.syncAnswer([
          {'op_id': ids[0], 'status': 'applied', 'server_id': 6},
          {'op_id': ids[1], 'status': 'duplicate', 'server_id': 7},
          {
            'op_id': ids[2],
            'status': 'rejected',
            'reason': 'overlap',
            'message': 'مسجلة',
          },
        ]);
      };
    await phone.engine.sync();

    expect((await ops()).map((o) => o.state), [
      OpState.applied,
      OpState.applied,
      OpState.rejected,
    ]);
    expect((await ops()).last.message, 'مسجلة');
    expect((await rows()).map((r) => r.serverId), [6, 7, null]);
    await pumpEventQueue();
    expect(phone.engine.status.value.needAttention, 1);
    expect(phone.engine.status.value.waiting, 0);
  });

  test('T3: after a timeout the same op is sent again', () async {
    phone.answer = (request) async => throw DioException.receiveTimeout(
      timeout: Duration.zero,
      requestOptions: request,
    );
    expect(await save('a'), isA<SaveQueued>());
    final waiting = (await ops()).single;
    expect((waiting.state, waiting.attempts), (OpState.pending, 1));

    phone.answer = FakePhone.applyAll;
    await phone.engine.sync();
    expect(phone.sent, hasLength(2));
    expect(phone.sent[1].single['op_id'], phone.sent[0].single['op_id']);
    expect((await ops()).single.state, OpState.applied);
  });

  test(
    'T3: retries by itself, and at once when the connection is back',
    () async {
      final quick = FakePhone(backoff: const [Duration(milliseconds: 20)])
        ..offline = true;
      addTearDown(quick.dispose);
      await quick.engine.save(
        [_recitation('a')],
        write: (_) async {},
        undo: (_) async {},
      );
      quick.offline = false;
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(
        (await quick.db.select(quick.db.outbox).get()).single.state,
        OpState.applied,
      );

      phone.offline = true;
      phone.connection.add(false);
      await save('b');
      phone
        ..offline = false
        ..connection.add(true);
      await pumpEventQueue(times: 50);
      await phone.engine.idle();
      expect((await ops()).single.state, OpState.applied);
    },
  );

  test(
    'T4: an op caught mid-request is waiting again after a restart',
    () async {
      phone.offline = true;
      await save('a');
      await phone.db.markSending(await ops());
      expect((await ops()).single.state, OpState.sending);
      await phone.db.recoverInterrupted();
      expect((await ops()).single.state, OpState.pending);
    },
  );

  test('T5: many triggers share one request', () async {
    phone.offline = true;
    await save('a');
    phone.offline = false;
    await Future.wait([for (var i = 0; i < 5; i++) phone.engine.sync()]);
    expect(phone.sent, hasLength(2), reason: 'one offline, one online');
  });

  test('a save made while another is on its way is sent too', () async {
    final gate = Completer<void>();
    phone.answer = (request) async {
      await gate.future;
      return FakePhone.applyAll(request);
    };
    final first = save('a');
    await pumpEventQueue();
    final second = save('b');
    await pumpEventQueue();
    gate.complete();
    expect(await first, isA<SaveApplied>());
    expect(await second, isA<SaveApplied>());
    expect(phone.sent.map((batch) => batch.length), [1, 1]);
  });

  test('T6: an ended session keeps the saves and says so', () async {
    final events = <Object>[];
    final sub = phone.net.events.stream.listen(events.add);
    addTearDown(sub.cancel);
    phone.answer = (_) async => FakeServer.error(401, 'انتهت');
    expect(await save('a'), isA<SaveQueued>());
    expect((await ops()).single.state, OpState.pending);
    expect((await ops()).single.attempts, 0);
    await pumpEventQueue();
    expect(events.whereType<SessionExpired>(), isNotEmpty);
  });

  test('T12: a user never sends or sees another user\'s saves', () async {
    phone.offline = true;
    await save('a');
    final mine = phone.db;
    // Keep user 2's storage open, as a file on the phone would stay.
    phone
      ..offline = false
      ..userId = 3;
    await phone.engine.resume();
    await phone.engine.idle();
    expect(identical(phone.db, mine), isFalse);
    expect(await ops(), isEmpty);
    expect(phone.sent, hasLength(1), reason: 'only the failed offline try');
  });

  test('T11: signing out wipes only that user\'s storage', () async {
    await phone.engine.resume();
    await phone.engine.idle();
    await phone.store.wipe(2);
    expect(phone.deleted, [2]);
  });

  test('a refusal with the form open goes back to the form', () async {
    phone.answer = (r) async => FakePhone.replay(r, 'sync_overlap');
    final outcome = await save('a') as SaveRefused;
    expect(outcome.reason, RefusalReason.overlap);
    expect(outcome.failure.fieldErrors.keys, ['from_page']);
    expect(await rows(), isEmpty);
    expect(await ops(), isEmpty);
  });

  test('a slow server does not hold the form', () async {
    final slow = FakePhone(patience: const Duration(milliseconds: 20));
    addTearDown(slow.dispose);
    final gate = Completer<void>();
    slow.answer = (request) async {
      await gate.future;
      return FakePhone.applyAll(request);
    };
    expect(
      await slow.engine.save(
        [_recitation('a')],
        write: (_) async {},
        undo: (_) async {},
      ),
      isA<SaveQueued>(),
    );
    gate.complete();
    await slow.engine.idle();
    expect(
      (await slow.db.select(slow.db.outbox).get()).single.state,
      OpState.applied,
    );
  });

  test('one malformed save does not hold the others back', () async {
    phone.offline = true;
    for (final id in ['a', 'bad', 'c']) {
      await save(id);
    }
    phone
      ..offline = false
      ..answer = (request) async {
        final sent = ((request.data as Map)['ops'] as List).cast<Map>();
        final bad = sent.any(
          (op) => (op['payload'] as Map)['client_uuid'] == 'bad',
        );
        return bad
            ? FakeServer.error(422, 'غير صالحة', code: 'validation_failed')
            : FakePhone.applyAll(request);
      };
    await phone.engine.sync();
    expect((await ops()).map((o) => o.state), [
      OpState.applied,
      OpState.rejected,
      OpState.applied,
    ]);
  });

  test('a server error on one save is tried again, then reported', () async {
    phone.answer = (request) async => FakePhone.syncAnswer([
      {
        'op_id': phone.sent.last.single['op_id'],
        'status': 'rejected',
        'reason': 'server_error',
        'message': 'خطأ',
      },
    ]);
    expect(await save('a'), isA<SaveQueued>());
    for (var i = 0; i < 5; i++) {
      await phone.engine.sync();
    }
    expect((await ops()).single.state, OpState.rejected);
  });

  test('changes to a record the server refused wait for it', () async {
    phone.offline = true;
    await save('a');
    phone
      ..offline = false
      ..answer = (r) async => FakePhone.replay(r, 'sync_cycle_changed');
    await phone.engine.sync();
    await phone.db.enqueue([
      const NewOp(
        type: OpType.recitationUpdate,
        entityId: 'a',
        payload: {'client_uuid': 'a'},
      ),
    ], now: phone.clock);
    final before = phone.sent.length;
    await phone.engine.sync();
    expect(phone.sent, hasLength(before));

    phone.answer = FakePhone.applyAll;
    await phone.db.retryEntity('a');
    await phone.engine.sync();
    expect(phone.sent.last.map((o) => o['type']), [
      'recitation.create',
      'recitation.update',
    ]);
  });

  test('a new session counts as one save, shown by what went wrong', () async {
    phone.offline = true;
    await phone.engine.save(
      const [
        NewOp(type: OpType.attendanceOpen, entityId: 's', payload: {}),
        NewOp(
          type: OpType.attendanceRecords,
          entityId: 's',
          payload: {'records': <Object>[]},
        ),
      ],
      write: (_) async {},
      undo: (_) async {},
    );
    expect(await phone.engine.unsent(), 1);

    phone
      ..offline = false
      ..answer = (r) async => FakePhone.replay(r, 'sync_dependency_failed');
    await phone.engine.sync();
    final shown = asSaves(await ops()).single;
    expect(shown.type, OpType.attendanceOpen);
    expect(shown.message, contains('هذه الحلقة'));
  });

  group('T10: the local copy', () {
    test('is replaced by a new answer and kept by 304', () async {
      await phone.engine.refresh();
      final circles = await phone.db.select(phone.db.circles).get();
      expect(circles, isNotEmpty);
      expect(await phone.db.select(phone.db.students).get(), isNotEmpty);

      phone.answer = (_) async => ResponseBody.fromString('', 304);
      expect(await phone.engine.refresh(), isNull);
      final kept = await phone.db.select(phone.db.circles).get();
      expect(kept.map((c) => c.id), circles.map((c) => c.id));
    });

    test('sends back the version it has', () async {
      phone.answer = (_) async => FakeServer.json(
        200,
        fixture('snapshot'),
        headers: {
          'etag': ['"v1"'],
        },
      );
      await phone.engine.refresh();
      await phone.engine.refresh();
      expect(phone.net.server.requests.last.headers['If-None-Match'], '"v1"');
    });

    test('keeps what is not sent yet', () async {
      phone.offline = true;
      await save('mine');
      phone
        ..offline = false
        ..answer = (request) async => request.path.endsWith('/sync')
            ? throw DioException.connectionError(
                requestOptions: request,
                reason: 'off',
              )
            : FakeServer.json(200, fixture('snapshot'));
      await phone.engine.refresh();
      expect((await rows()).map((r) => r.localId), contains('mine'));
      expect(await rows(), hasLength(greaterThan(1)));
    });

    test('keeps a record saved while the answer was on its way', () async {
      final gate = Completer<void>();
      phone.answer = (request) async {
        if (request.path.endsWith('/sync')) return FakePhone.applyAll(request);
        await gate.future;
        return FakeServer.json(200, fixture('snapshot'));
      };
      final refreshing = phone.engine.refresh();
      await pumpEventQueue();
      expect(await save('new'), isA<SaveApplied>());
      gate.complete();
      await refreshing;
      expect((await rows()).map((r) => r.localId), contains('new'));
    });

    test('stays when the server cannot be reached', () async {
      await phone.engine.refresh();
      phone.offline = true;
      expect(await phone.engine.refresh(), isA<OfflineFailure>());
      expect(await phone.db.select(phone.db.circles).get(), isNotEmpty);
    });
  });
}
