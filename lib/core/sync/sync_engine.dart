import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/local_db/local_store.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/core/sync/sync_results.dart';
import 'package:masjid/core/sync/sync_status.dart';
import 'package:uuid/uuid.dart';

/// Changes local rows. Runs in the transaction that queues the save.
typedef LocalWrite = Future<void> Function(AppDatabase db);

/// The only way a save leaves this phone, and the only writer of the local
/// copy of the server's data.
///
/// Every save is stored and queued first, then sent. Without a connection it
/// simply waits. Sending twice is harmless: the server knows each op id.
class SyncEngine {
  SyncEngine({
    required this.store,
    required this.api,
    required Stream<bool> connection,
    this.now = DateTime.now,
    String Function()? newId,
    this.patience = const Duration(seconds: 8),
    this.backoff = const [
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(minutes: 1),
      Duration(minutes: 5),
      Duration(minutes: 15),
    ],
  }) : _newId = newId ?? const Uuid().v4 {
    _connection = connection.listen(_onConnection);
  }

  static const _batchSize = 100;
  static const _snapshotMaxAge = Duration(minutes: 30);
  static const _maxServerErrors = 5;

  final LocalStore store;
  final ApiConsumer api;
  final DateTime Function() now;
  final String Function() _newId;

  /// How long a form waits before it closes and leaves the save to the queue.
  final Duration patience;

  /// Waits between attempts. The last one repeats.
  final List<Duration> backoff;

  final _status = ValueNotifier(const SyncStatus());
  ValueListenable<SyncStatus> get status => _status;

  final _changes = StreamController<void>.broadcast();

  /// Fires when a save is queued, sent or answered.
  Stream<void> get changes => _changes.stream;
  Set<(int, bool, OpState?)> _seen = const {};

  late final StreamSubscription<bool> _connection;
  StreamSubscription<List<OutboxOp>>? _outbox;
  AppDatabase? _watched;
  Timer? _retry;
  int _failures = 0;
  Future<void>? _running;
  Future<Failure?>? _refreshing;
  bool _again = false;

  // ── Life ────────────────────────────────────────────────────────────────

  /// Call after sign-in, on start, and when the app returns to the screen.
  Future<void> resume() async {
    await _watch();
    unawaited(sync());
    final updated = _status.value.updatedAt;
    if (updated == null || now().difference(updated) > _snapshotMaxAge) {
      unawaited(refresh());
    }
  }

  /// Follows the queue of whoever is signed in now.
  Future<void> _watch() async {
    final db = store.db;
    if (identical(db, _watched)) return;
    _watched = db;
    _retry?.cancel();
    _failures = 0;
    unawaited(_outbox?.cancel());
    _outbox = null;
    _status.value = SyncStatus(online: _status.value.online);
    if (db == null) return;

    _outbox = db.watchOutbox().listen(_onOutbox);
    final updated = await db.readMeta(SnapshotMeta.updatedAt);
    if (!identical(db, _watched) || updated == null) return;
    _status.value = _status.value.copyWith(
      updatedAt: () => DateTime.parse(updated),
    );
  }

  void _onOutbox(List<OutboxOp> ops) {
    final saves = asSaves(ops);
    final waiting = saves.where((o) => o.state.isWaiting);
    _status.value = _status.value.copyWith(
      waiting: waiting.length,
      needAttention: saves.where((o) => o.state.needsAttention).length,
      oldestWaiting: () => waiting.isEmpty ? null : waiting.first.createdAt,
    );
    // Being sent looks the same as waiting on every screen.
    final seen = {
      for (final o in ops)
        (o.seq, o.state.isWaiting, o.state.isWaiting ? null : o.state),
    };
    if (setEquals(seen, _seen)) return;
    _seen = seen;
    _changes.add(null);
  }

  void _onConnection(bool online) {
    final wasOnline = _status.value.online;
    _status.value = _status.value.copyWith(online: online);
    if (online && !wasOnline) {
      _failures = 0;
      unawaited(resume());
    }
  }

  /// Saves the server does not have, whatever holds them back.
  Future<int> unsent() async {
    final open = await store.db?.openOps();
    return open == null
        ? 0
        : asSaves(open.values.expand((o) => o).toList()).length;
  }

  /// Lets a request in flight finish, so its answer is not lost.
  Future<void> idle() async {
    await _running;
    await _refreshing;
  }

  Future<void> dispose() async {
    _retry?.cancel();
    await _connection.cancel();
    await _outbox?.cancel();
    await _changes.close();
  }

  // ── Saving ──────────────────────────────────────────────────────────────

  /// Stores [write] and queues [ops] together, sends them, and reports what
  /// happened. [undo] takes the local change back if the server refuses while
  /// the form is still open.
  Future<SaveOutcome> save(
    List<NewOp> ops, {
    required LocalWrite write,
    required LocalWrite undo,
  }) async {
    final db = store.db;
    if (db == null) {
      return const SaveRefused(
        RefusalReason.forbidden,
        SessionExpiredFailure(),
      );
    }
    await _watch();
    final ids = await db.transaction(() async {
      await write(db);
      return db.enqueue(ops, now: now(), newId: _newId);
    });

    await sync().timeout(patience, onTimeout: () {});
    if (!identical(store.db, db)) return const SaveQueued();

    return db.transaction(() async {
      final saved = await db.opsById(ids);
      final refused = saved.where((o) => o.state == OpState.rejected);
      if (refused.isNotEmpty) {
        await db.removeOps(saved.map((o) => o.seq));
        await undo(db);
        final first = refused.first;
        return SaveRefused(
          RefusalReason.parse(first.reason),
          refusalFailure(first.message, first.result),
        );
      }
      for (final op in saved) {
        if (op.state == OpState.conflict) return SaveConflicted(op.message);
      }
      return saved.every((o) => o.state == OpState.applied)
          ? SaveApplied([for (final op in saved) op.result ?? const {}])
          : const SaveQueued();
    });
  }

  // ── Sending ─────────────────────────────────────────────────────────────

  /// Sends what is waiting. Calls made while one runs share one more round, so
  /// nothing queued meanwhile is left behind.
  Future<void> sync() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _syncAll();
  }

  Future<void> _syncAll() async {
    await _watch();
    _retry?.cancel();
    _status.value = _status.value.copyWith(syncing: true);
    try {
      do {
        _again = false;
        final db = store.db;
        if (db == null) return;
        if (!await _drain(db)) return;
      } while (_again);
      _failures = 0;
    } finally {
      // Here and not in a callback: a save made right after must start a round.
      _running = null;
      _status.value = _status.value.copyWith(syncing: false);
    }
  }

  /// Sends until the queue is empty. False when it has to stop and wait.
  Future<bool> _drain(AppDatabase db, {int batchSize = _batchSize}) async {
    var size = batchSize;
    while (identical(store.db, db)) {
      final batch = await db.nextBatch(size);
      if (batch.isEmpty) {
        await db.pruneApplied();
        return true;
      }
      await db.markSending(batch);

      final List<Map<String, dynamic>> results;
      try {
        results = await _send(batch);
      } catch (e, stackTrace) {
        final failure = Failure.from(e, stackTrace);
        if (!identical(store.db, db)) return false;
        if (failure is ValidationFailure) {
          // One malformed op makes the server refuse the whole batch. Send
          // them one by one, so only that one stays behind.
          if (batch.length > 1) {
            await db.returnToQueue(batch, countAttempt: false);
            size = 1;
            continue;
          }
          await db.finish(
            batch.single,
            state: OpState.rejected,
            now: now(),
            reason: RefusalReason.validation.wire,
            message: failure.message,
          );
          continue;
        }
        await _onSendFailure(db, batch, failure);
        return false;
      }

      // Signed out meanwhile. The ops are sent again at the next sign-in.
      if (!identical(store.db, db)) return false;
      if (!await _store(db, batch, results)) {
        _scheduleRetry();
        return false;
      }
    }
    return false;
  }

  Future<List<Map<String, dynamic>>> _send(List<OutboxOp> batch) async {
    final response = await api.post(
      EndPoint.sync,
      data: {
        'ops': [
          for (final op in batch)
            {
              'op_id': op.opId,
              'type': op.type.wire,
              'client_created_at': op.createdAt.toUtc().toIso8601String(),
              'payload': op.payload,
            },
        ],
      },
    );
    return ((response['data'] as Map)['results'] as List)
        .cast<Map<String, dynamic>>();
  }

  /// False when some ops have to be sent again later.
  Future<bool> _store(
    AppDatabase db,
    List<OutboxOp> batch,
    List<Map<String, dynamic>> results,
  ) => db.transaction(() async {
    final byId = {for (final r in results) r['op_id']: r};
    var done = true;
    for (final op in batch) {
      final result = byId[op.opId] ?? const <String, dynamic>{};
      final serverBroke =
          RefusalReason.parse(result['reason'] as String?) ==
          RefusalReason.serverError;
      if (serverBroke && op.attempts < _maxServerErrors) {
        await db.returnToQueue([op], countAttempt: true);
        done = false;
        continue;
      }
      final state = await storeResult(db, op, result, now: now());
      if (state == OpState.pending) done = false;
    }
    return done;
  });

  Future<void> _onSendFailure(
    AppDatabase db,
    List<OutboxOp> batch,
    Failure failure,
  ) async {
    await db.returnToQueue(
      batch,
      countAttempt: failure is! SessionExpiredFailure,
    );
    switch (failure) {
      // Nothing can be sent until the next sign-in, which calls resume.
      case SessionExpiredFailure():
        return;
      case RateLimitedFailure(:final retryAfter) when retryAfter != null:
        _scheduleRetry(Duration(seconds: retryAfter));
      default:
        _scheduleRetry();
    }
  }

  void _scheduleRetry([Duration? wait]) {
    final step = _failures.clamp(0, backoff.length - 1);
    _failures++;
    _retry?.cancel();
    _retry = Timer(wait ?? backoff[step], sync);
  }

  // ── The local copy ──────────────────────────────────────────────────────

  /// Brings the local copy up to date. Returns why it could not, or null.
  Future<Failure?> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<Failure?> _refresh() async {
    await _watch();
    final db = store.db;
    if (db == null) return const SessionExpiredFailure();

    final etag = await db.readMeta(SnapshotMeta.etag) ?? '';
    final unsynced = await db.unsyncedEntities();
    final lastSeq = await db.lastSeq();
    try {
      final answer = await api.getIfChanged(
        EndPoint.snapshot,
        etag: etag.isEmpty ? null : etag,
      );
      if (!identical(store.db, db)) return const SessionExpiredFailure();
      final time = now();
      if (answer == null) {
        await db.writeMeta(
          SnapshotMeta.updatedAt,
          time.toUtc().toIso8601String(),
        );
      } else {
        await storeSnapshot(
          db,
          (answer.data as Map)['data'] as Map<String, dynamic>,
          etag: answer.etag,
          now: time,
          changedMeanwhile: {...unsynced, ...await db.entitiesSince(lastSeq)},
        );
      }
      _status.value = _status.value.copyWith(updatedAt: () => time);
      return null;
    } catch (e, stackTrace) {
      return Failure.from(e, stackTrace);
    }
  }
}
