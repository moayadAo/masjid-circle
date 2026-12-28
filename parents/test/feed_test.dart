import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/feature/feed/data/feed_event.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/feature/feed/presentation/feed_cubit.dart';

import 'package:masjid_parents/routing/routes.dart';

import 'support/app.dart';

void main() {
  List<FeedEvent> events() => [
    for (final row in fixture('feed')['data'] as List)
      FeedEvent.fromJson(row as Map<String, dynamic>),
  ];

  test('every event says what happened and when', () {
    expect(
      [for (final e in events()) (e.text, e.day)],
      [
        ('نشكر أنس الخطيب على اجتهاده في «حلقة النور».', '2026-12-24'),
        ('إضافة 10 نقاط، تعديل يدوي', '2026-12-24'),
        ('سمّع صفحات 4 – 5، جيد جداً', '2026-12-24'),
        ('اختبار الجزء 30، جيد جداً', '2026-12-23'),
        ('سمّع صفحات 1 – 3، ممتاز', '2026-12-23'),
        ('غائب في حلقة النور', '2026-12-22'),
      ],
    );
  });

  test('an event of a kind this version does not know is still shown', () {
    final event = FeedEvent.fromJson(const {
      'id': 9,
      'type': 'new_kind',
      'type_label': 'خبر جديد',
      'student': {'id': 1, 'name': 'أنس'},
      'payload': <Object>[],
      'occurred_at': null,
      'read_at': null,
    });
    expect(
      (event.kind, event.text, event.day),
      (FeedKind.other, 'خبر جديد', null),
    );
  });

  test('a message to all parents, and a corrected attendance', () {
    final message = FeedEvent.fromJson(const {
      'id': 1,
      'type': 'announcement',
      'type_label': 'رسالة من المسجد',
      'student': null,
      'payload': {'title': 'عطلة', 'body': 'لا دوام غدًا.'},
    });
    expect(
      (message.title, message.text, message.childId),
      ('عطلة', 'لا دوام غدًا.', null),
    );
    expect(Routes.event(message.kind, message.childId), isNull);
    final corrected = FeedEvent.fromJson(const {
      'id': 2,
      'type': 'attendance_corrected',
      'student': {'id': 1, 'name': 'أنس'},
      'payload': {'status_label': 'حاضر', 'circle': 'حلقة النور'},
    });
    expect(corrected.text, 'صُحّح الحضور: حاضر في حلقة النور');
    expect(
      Routes.event(corrected.kind, corrected.childId),
      '/child/1?tab=attendance',
    );
  });

  test('points taken away and marks', () {
    FeedEvent read(String type, Map<String, Object?> payload) =>
        FeedEvent.fromJson({'id': 1, 'type': type, 'payload': payload});
    expect(
      read('points_manual', {'points': -5, 'reason_label': 'إزعاج'}).text,
      'خصم 5 نقاط، إزعاج',
    );
    expect(
      read('exam_result', {
        'range_label': 'الأجزاء 1 – 3',
        'score': 92,
        'max_score': 100,
        'passed': true,
      }).text,
      'اختبار الأجزاء 1 – 3، \u206692 / 100\u2069، ناجح',
    );
  });

  group('reading', () {
    late ParentPhone phone;
    late FeedCubit cubit;
    setUp(() async {
      phone = ParentPhone();
      await phone.signIn();
      cubit = FeedCubit(getIt());
      addTearDown(() => cubit.close());
      await cubit.load();
    });

    List<bool> read() => [for (final e in cubit.state.items!) e.isRead];
    int unread() => getIt<FeedRepository>().unread.value;

    test('one event tells the server once', () async {
      expect(unread(), 6);
      final event = cubit.state.items!.first;
      await cubit.read(event);
      await cubit.read(event);
      expect(read(), [true, ...List.filled(5, false)]);
      expect(unread(), 5);
      expect(
        phone.paths.where((p) => p == EndPoint.readEvent(6)),
        hasLength(1),
      );
    });

    test('without a connection it is unread again later', () async {
      phone.server.answer = except('/read', offline);
      await cubit.read(cubit.state.items!.first);
      await cubit.refresh();
      expect(read(), List.filled(6, false));
      expect(unread(), 6);
    });

    test('all of them', () async {
      expect(await cubit.readAll(), isNull);
      expect(read(), List.filled(6, true));
      expect(unread(), 0);
    });

    test('all of them, refused', () async {
      phone.server.answer = except('/read-all', offline);
      expect(await cubit.readAll(), isNotNull);
      expect(read(), List.filled(6, false));
    });

    test('an event that was corrected later is news again', () async {
      await cubit.read(cubit.state.items!.first);
      await cubit.refresh();
      expect(read(), List.filled(6, false));
    });
  });

  testWidgets('pressing an absence opens the attendance of that child', (
    tester,
  ) async {
    final phone = ParentPhone();
    await phone.signIn();
    await openApp(tester);
    expect(find.text('6'), findsOneWidget);
    await press(tester, 'المستجدات');
    await press(tester, 'غائب في حلقة النور');
    expect(phone.paths, contains(EndPoint.readEvent(1)));
    expect(phone.paths, contains(EndPoint.attendance(1)));
    expect(find.widgetWithText(Tab, 'الحضور'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('nothing yet', (tester) async {
    final empty = fixture('feed');
    empty['data'] = <Object>[];
    (empty['meta'] as Map)['unread_count'] = 0;
    final phone = ParentPhone(
      answer: except('/feed', (_) async => FakeServer.json(200, empty)),
    );
    await phone.signIn();
    await openApp(tester);
    await press(tester, 'المستجدات');
    expect(find.textContaining('لا جديد بعد'), findsOneWidget);
    expect(find.text('تحديد الكل كمقروء'), findsNothing);
    await closeApp(tester);
  });
}
