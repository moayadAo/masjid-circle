import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:masjid/core/di/register_services.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/diagnostics/device_details.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/local_db/local_store.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/dio_consumer.dart';
import 'package:masjid/core/network/session_events.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/feature/notifications/data/push/push_source.dart';

import 'harness.dart';

/// Firebase, as far as the app sees it. No permission unless a test gives it.
class FakePush implements PushSource {
  String? address;
  int forgotten = 0;
  final tokens = StreamController<String>.broadcast();
  final arriving = StreamController<PushMessage>.broadcast();
  final pressed = StreamController<PushMessage>.broadcast();

  @override
  Future<String?> token() async => address;
  @override
  Stream<String> get tokenChanges => tokens.stream;
  @override
  Future<void> forgetToken() async => forgotten++;
  @override
  Stream<PushMessage> get received => arriving.stream;
  @override
  Stream<PushMessage> get opened => pressed.stream;
}

/// A phone with its own storage, a server, and a connection to switch off.
class FakePhone {
  FakePhone({
    this.patience = const Duration(seconds: 8),
    this.backoff = const [Duration(hours: 1)],
    int? Function()? currentUserId,
  }) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    store = LocalStore(
      currentUserId: currentUserId ?? () => userId,
      open: (_) => AppDatabase(NativeDatabase.memory()),
      deleteFile: (id) async => deleted.add(id),
    );
    net = fakeApi((request) async {
      if (offline) {
        throw DioException.connectionError(
          requestOptions: request,
          reason: 'off',
        );
      }
      return answer(request);
    }, diagnostics: diagnostics);
    engine = SyncEngine(
      store: store,
      api: net.api,
      connection: connection.stream,
      now: () => clock,
      patience: patience,
      backoff: backoff,
    );
  }

  final Duration patience;
  final List<Duration> backoff;

  int? userId = 2;
  bool offline = false;
  DateTime clock = DateTime.utc(2026, 12, 24, 14);
  final connection = StreamController<bool>();
  final deleted = <int>[];

  /// The server. Applies every op unless a test says otherwise.
  Future<ResponseBody> Function(RequestOptions request) answer = applyAll;

  final diagnostics = Diagnostics(
    readDevice: () async => const DeviceDetails(
      osVersion: 'Android 14 (SDK 34)',
      model: 'Samsung A15',
    ),
  );
  final push = FakePush();
  late final LocalStore store;
  late final ({DioConsumer api, FakeServer server, SessionEvents events}) net;
  late final SyncEngine engine;

  AppDatabase get db => store.db!;

  /// Puts this phone behind the app's own repositories and screens.
  void install() {
    getIt.allowReassignment = true;
    getIt
      ..registerSingleton<SyncEngine>(engine)
      ..registerSingleton<ApiConsumer>(net.api)
      ..registerSingleton<Diagnostics>(diagnostics)
      ..registerSingleton<PushSource>(push);
    registerServices(getIt);
  }

  Future<List<OutboxOp>> ops() => db.select(db.outbox).get();

  /// The ops of every sync request so far.
  List<List<Map<String, dynamic>>> get sent => [
    for (final request in net.server.requests)
      if (request.path.endsWith('/sync'))
        ((request.data as Map)['ops'] as List).cast<Map<String, dynamic>>(),
  ];

  Future<void> dispose() async {
    await engine.idle();
    await engine.dispose();
    await store.close();
    await connection.close();
  }

  static Future<ResponseBody> applyAll(RequestOptions request) async {
    if (!request.path.endsWith('/sync')) {
      return FakeServer.json(200, fixture('snapshot'));
    }
    return syncAnswer([
      for (final (i, op) in ((request.data as Map)['ops'] as List).indexed)
        {
          'op_id': (op as Map)['op_id'],
          'status': 'applied',
          // Past the ids of the snapshot, and one for a whole session.
          'server_id': '${op['type']}'.startsWith('attendance') ? 100 : 101 + i,
        },
    ]);
  }

  /// The usual copy, with a circle the teacher only helps in.
  static Future<ResponseBody> withHelpedCircle(RequestOptions request) async {
    if (!request.path.endsWith('/offline/bootstrap')) return applyAll(request);
    final snapshot = fixture('snapshot');
    (snapshot['data'] as Map)['helper_circles'] = [
      {
        'id': 3,
        'name': 'حلقة التقوى',
        'students': [
          {'id': 5, 'full_name': 'بلال النجار', 'public_code': 'STU-BILA0005'},
        ],
      },
    ];
    return FakeServer.json(200, snapshot);
  }

  /// Puts the ids of the sent ops on a recorded answer.
  static ResponseBody replay(RequestOptions request, String name) {
    final results = (fixture(name)['data'] as Map)['results'] as List;
    final ops = (request.data as Map)['ops'] as List;
    return syncAnswer([
      for (final (i, op) in ops.indexed)
        {...results[i] as Map<String, dynamic>, 'op_id': (op as Map)['op_id']},
    ]);
  }

  /// Answers one attendance save: someone else marked [student] meanwhile.
  static Future<ResponseBody> Function(RequestOptions) conflictOn({
    required int student,
    required String server,
    required String client,
  }) => (request) async {
    final ops = (request.data as Map)['ops'] as List;
    return syncAnswer([
      {
        'op_id': (ops.single as Map)['op_id'],
        'status': 'conflict',
        'message': 'عدّل شخص آخر الحضور',
        'conflicts': [
          {
            'student_id': student,
            'server': {
              'status': server,
              'note': null,
              'updated_at': '2026-12-24T15:00:00+00:00',
            },
            'client': {'status': client, 'note': null},
          },
        ],
      },
    ]);
  };

  static ResponseBody syncAnswer(List<Map<String, dynamic>> results) =>
      FakeServer.json(200, {
        'data': {'results': results},
        'status': true,
      });
}
