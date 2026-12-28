import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/snapshot.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/data/parents_notice.dart';
import 'package:masjid/feature/attendance/presentation/cubit/attendance_detail_cubit.dart';
import 'package:masjid/feature/attendance/presentation/pages/attendance_session_page.dart';
import 'package:masjid/feature/attendance/widgets/parents_notice_card.dart';

import '../support/harness.dart';
import '../support/offline.dart';

/// Tomorrow, whenever the test runs.
final _later = DateTime.now().add(const Duration(days: 1));

Map<String, dynamic> _notice(String state) => {
  'state': state,
  'absent': 2,
  'late': 1,
  'reachable': 1,
  'send_at': state == 'scheduled' ? _later.toIso8601String() : null,
};

void main() {
  late FakePhone phone;
  late String state;
  late List<String> actions;

  Future<ResponseBody> answer(RequestOptions request) async {
    if (request.path.endsWith('/parents-notice')) {
      actions.add((request.data as Map)['action'] as String);
      return switch (actions.last) {
        'hold' => FakeServer.json(200, fixture('parents_notice_held')),
        'send' => FakeServer.json(200, fixture('parents_notice_sent')),
        _ => FakeServer.json(409, fixture('parents_notice_unavailable')),
      };
    }
    if (request.path.endsWith('/attendance-sessions/2')) {
      final session = fixture('session');
      (session['data'] as Map)['parents_notice'] = _notice(state);
      return FakeServer.json(200, session);
    }
    return FakePhone.applyAll(request);
  }

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn();
    state = 'scheduled';
    actions = [];
    phone = FakePhone()
      ..answer = answer
      ..install();
  });

  test('the line says who is told about what, and when', () {
    ParentsNotice notice(int absent, int late, int reachable) => ParentsNotice(
      state: ParentsNoticeState.scheduled,
      sessionId: 2,
      absent: absent,
      late: late,
      reachable: reachable,
      sendAt: DateTime(2026, 12, 24, 17, 5),
    );
    final now = DateTime(2026, 12, 24, 16, 45);
    String plain(ParentsNotice n, DateTime now) =>
        n.text(now).replaceAll(RegExp('[\u2066\u2069]'), '');

    expect(
      plain(notice(1, 0, 1), now),
      'يصل إشعار الغياب إلى أهل طالب واحد الساعة 17:05.',
    );
    expect(
      plain(notice(2, 1, 3), now),
      'يصل إشعار الغياب والتأخر إلى أهل 3 طلاب الساعة 17:05.',
    );
    expect(plain(notice(0, 2, 2), now), contains('التأخر إلى أهل طالبين'));
    expect(
      plain(notice(1, 0, 1), DateTime(2026, 12, 23, 23)),
      contains('غدًا الساعة 17:05'),
    );
    expect(
      plain(notice(1, 0, 1), DateTime(2026, 12, 24, 18)),
      contains('بعد قليل'),
    );
  });

  test('says nothing where there is nothing to decide', () {
    for (final (code, shown) in [
      ('none', false),
      ('unlinked', false),
      ('off', false),
      ('added_later', false),
      ('held', true),
      ('scheduled', true),
      ('sent', true),
    ]) {
      final notice = ParentsNotice.from(_notice(code), sessionId: 2)!;
      expect(notice.isShown, shown, reason: code);
    }
    expect(ParentsNotice.from(null, sessionId: 2), isNull);
  });

  group('after saving', () {
    tearDown(() => phone.dispose());

    Future<AttendanceDetailCubit> saved(Map<int, String> marks) async {
      await phone.engine.refresh();
      final cubit = AttendanceDetailCubit(
        repository: getIt<AttendanceRepository>(),
        localId: serverLocalId(2),
      );
      await cubit.load();
      await cubit.setMarks(marks);
      await cubit.save();
      return cubit;
    }

    test('the teacher hears what the parents will', () async {
      final cubit = await saved({1: 'absent'});
      expect(cubit.state.parentsNotice?.state, ParentsNoticeState.scheduled);
      await cubit.close();
    });

    test('nobody absent or late: the server is not even asked', () async {
      final cubit = await saved({
        for (final id in [1, 2, 3, 7]) id: 'present',
      });
      expect(cubit.state.parentsNotice, isNull);
      expect(phone.net.server.requests.last.path, endsWith('/sync'));
      await cubit.close();
    });

    test('a connection lost right after saving costs nothing', () async {
      final others = phone.answer;
      phone.answer = (request) async {
        final result = await others(request);
        if (request.path.endsWith('/sync')) phone.offline = true;
        return result;
      };
      final cubit = await saved({1: 'absent'});
      expect(cubit.state.outcome?.refusalMessage, isNull);
      expect(cubit.state.parentsNotice, isNull);
      await cubit.close();
    });
  });

  group('the line', () {
    Future<void> open(WidgetTester tester) async {
      await during(tester, phone.engine.refresh);
      await pumpScreen(
        tester,
        AttendanceSessionPage(localId: serverLocalId(2)),
      );
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    testWidgets('holds back, and says why sending again did not work', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('لا ترسل'));
      await settle(tester);
      expect(actions, ['hold']);
      expect(find.textContaining('لن يصل إشعار'), findsOneWidget);
      expect(find.text('أرسل الآن'), findsNothing);

      await tester.tap(find.text('إرسال الإشعار'));
      await settle(tester);
      expect(find.textContaining('لا يوجد إشعار ينتظر'), findsOneWidget);
      expect(find.textContaining('لن يصل إشعار'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('sends now, and then there is nothing left to press', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('أرسل الآن'));
      await settle(tester);
      expect(actions, ['send']);
      expect(find.textContaining('أُرسل إشعار'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ParentsNoticeCard),
          matching: find.byType(TextButton),
        ),
        findsNothing,
      );
      await stop(tester);
    });

    testWidgets('is not there when no parent is linked', (tester) async {
      state = 'unlinked';
      await open(tester);
      expect(find.byType(ParentsNoticeCard), findsNothing);
      await stop(tester);
    });
  });
}
