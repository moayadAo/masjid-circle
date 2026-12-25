import 'package:flutter/foundation.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/sync_op.dart';

/// How far a record on this phone is from the server.
enum SyncMark {
  synced,
  waiting,
  refused,
  conflict;

  static SyncMark of(Iterable<OutboxOp> openOps) {
    var mark = synced;
    for (final op in openOps) {
      if (op.state == OpState.conflict) return conflict;
      if (op.state == OpState.rejected) mark = refused;
      if (op.state.isWaiting && mark == synced) mark = waiting;
    }
    return mark;
  }
}

/// What the badge and the banners show.
@immutable
class SyncStatus {
  const SyncStatus({
    this.online = true,
    this.syncing = false,
    this.waiting = 0,
    this.needAttention = 0,
    this.oldestWaiting,
    this.updatedAt,
  });

  final bool online;
  final bool syncing;
  final int waiting;
  final int needAttention;
  final DateTime? oldestWaiting;

  /// When the local copy was last confirmed by the server.
  final DateTime? updatedAt;

  /// The server refuses a save older than a week.
  static const _warnAfter = Duration(days: 5);

  bool isExpiring(DateTime now) =>
      oldestWaiting != null && now.difference(oldestWaiting!) > _warnAfter;

  SyncStatus copyWith({
    bool? online,
    bool? syncing,
    int? waiting,
    int? needAttention,
    DateTime? Function()? oldestWaiting,
    DateTime? Function()? updatedAt,
  }) => SyncStatus(
    online: online ?? this.online,
    syncing: syncing ?? this.syncing,
    waiting: waiting ?? this.waiting,
    needAttention: needAttention ?? this.needAttention,
    oldestWaiting: oldestWaiting == null ? this.oldestWaiting : oldestWaiting(),
    updatedAt: updatedAt == null ? this.updatedAt : updatedAt(),
  );

  @override
  bool operator ==(Object other) =>
      other is SyncStatus &&
      other.online == online &&
      other.syncing == syncing &&
      other.waiting == waiting &&
      other.needAttention == needAttention &&
      other.oldestWaiting == oldestWaiting &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    online,
    syncing,
    waiting,
    needAttention,
    oldestWaiting,
    updatedAt,
  );
}
