import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:masjid/core/sync/outbox.dart';
import 'package:masjid/core/sync/sync_op.dart';

part 'app_database.g.dart';

/// The circles the user teaches or helps in, as of the last snapshot.
@DataClassName('LocalCircle')
class Circles extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();

  TextColumn get teacherRole => text().nullable()();
  TextColumn get schedules => text().map(const JsonListConverter())();

  /// The user only records recitations here. No attendance, points or reports.
  BoolColumn get isHelper => boolean().withDefault(const Constant(false))();

  /// Order of the server's list.
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LocalStudent')
class Students extends Table {
  IntColumn get circleId => integer()();
  IntColumn get id => integer()();
  TextColumn get fullName => text()();
  TextColumn get publicCode => text()();
  TextColumn get status => text()();

  /// Null in a circle the user only helps in: the server does not say.
  IntColumn get pointsTotal => integer().nullable()();

  @override
  Set<Column> get primaryKey => {circleId, id};
}

/// One session per circle and day, whether the server has it yet or not.
@DataClassName('LocalSession')
class Sessions extends Table {
  /// The `client_uuid` for a session made here, `server-<id>` otherwise.
  TextColumn get localId => text()();
  IntColumn get serverId => integer().nullable()();
  IntColumn get circleId => integer()();

  /// `yyyy-MM-dd` in the mosque's time.
  TextColumn get date => text()();
  TextColumn get status => text()();
  TextColumn get notes => text().nullable()();

  /// When the teacher began a session made here. The server checks it against
  /// the lesson's time.
  DateTimeColumn get startedAt => dateTime().nullable()();

  /// Being marked, not saved yet. Kept so a phone call does not lose it.
  BoolColumn get isDraft => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {localId};

  @override
  List<Set<Column>> get uniqueKeys => [
    {circleId, date},
  ];
}

@DataClassName('LocalRecord')
class AttendanceRecords extends Table {
  TextColumn get sessionId =>
      text().references(Sessions, #localId, onDelete: KeyAction.cascade)();
  IntColumn get studentId => integer()();
  TextColumn get status => text()();
  TextColumn get note => text().nullable()();

  /// When the server last changed it, as far as this phone knows. Sent back
  /// with an edit so the server can tell whether someone else changed it since.
  TextColumn get baseUpdatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {sessionId, studentId};
}

@DataClassName('LocalRecitation')
class Recitations extends Table {
  /// The `client_uuid` for one made here, `server-<id>` otherwise.
  TextColumn get localId => text()();
  IntColumn get serverId => integer().nullable()();
  IntColumn get circleId => integer()();
  IntColumn get studentId => integer()();
  TextColumn get recitedAt => text()();

  /// The rest of the fields, named as the server names them.
  TextColumn get data => text().map(const JsonMapConverter())();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Saves on their way to the server, in the order the teacher made them.
@DataClassName('OutboxOp')
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get opId => text().unique()();
  TextColumn get type => textEnum<OpType>()();

  /// The local row this op is about.
  TextColumn get entityId => text()();
  TextColumn get payload => text().map(const JsonMapConverter())();

  /// Names shown in the sync centre. Kept here because the circle may be gone
  /// from the snapshot by the time the op fails.
  TextColumn get circleName => text().nullable()();
  TextColumn get studentName => text().nullable()();

  TextColumn get state =>
      textEnum<OpState>().withDefault(Constant(OpState.pending.name))();
  TextColumn get reason => text().nullable()();
  TextColumn get message => text().nullable()();

  /// The whole answer for this op: field errors, or the server's version.
  TextColumn get result => text().map(const JsonMapConverter()).nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
}

/// Small facts about this copy: snapshot version, last update.
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// What was typed in a form that only the server can take, until it does.
/// Lessons do not belong here: their saves wait in [Outbox].
class Drafts extends Table {
  TextColumn get key => text()();
  TextColumn get data => text().map(const JsonMapConverter())();
  BlobColumn get image => blob().nullable()();

  @override
  Set<Column> get primaryKey => {key};
}

/// What one user keeps on the phone. Every user has a file of their own, so
/// nobody sees or sends another person's work.
@DriftDatabase(
  tables: [
    Circles,
    Students,
    Sessions,
    AttendanceRecords,
    Recitations,
    Outbox,
    Meta,
    Drafts,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await recoverInterrupted();
    },
  );

  Future<String?> readMeta(String key) async => (await (select(
    meta,
  )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeMeta(String key, String value) => into(
    meta,
  ).insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));

  Future<Draft?> readDraft(String key) => _draft(key).getSingleOrNull();
  Stream<Draft?> watchDraft(String key) => _draft(key).watchSingleOrNull();

  SimpleSelectStatement<$DraftsTable, Draft> _draft(String key) =>
      select(drafts)..where((d) => d.key.equals(key));

  Future<void> writeDraft(
    String key,
    Map<String, dynamic> data, {
    Uint8List? image,
  }) => into(drafts).insertOnConflictUpdate(
    // Written even when null, so a removed picture does not stay behind.
    DraftsCompanion.insert(key: key, data: data, image: Value(image)),
  );

  Future<void> deleteDraft(String key) =>
      (delete(drafts)..where((d) => d.key.equals(key))).go();
}

class JsonMapConverter extends TypeConverter<Map<String, dynamic>, String> {
  const JsonMapConverter();

  @override
  Map<String, dynamic> fromSql(String value) =>
      jsonDecode(value) as Map<String, dynamic>;

  @override
  String toSql(Map<String, dynamic> value) => jsonEncode(value);
}

class JsonListConverter
    extends TypeConverter<List<Map<String, dynamic>>, String> {
  const JsonListConverter();

  @override
  List<Map<String, dynamic>> fromSql(String value) =>
      (jsonDecode(value) as List).cast<Map<String, dynamic>>();

  @override
  String toSql(List<Map<String, dynamic>> value) => jsonEncode(value);
}
