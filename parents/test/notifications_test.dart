import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/push/push_source.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/settings/data/preferences_repository.dart';
import 'package:masjid_parents/feature/settings/presentation/preferences_cubit.dart';

import 'support/app.dart';

void main() {
  late ParentPhone phone;
  setUp(() => phone = ParentPhone()..push.address = 'a:1');

  List<String> devices() => [
    for (final r in phone.server.requests)
      if (r.path.contains('/devices')) '${r.method} ${r.path.split('/').last}',
  ];
  SwitchListTile ring(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(SwitchListTile, label));

  group('whose phone this is', () {
    testWidgets('is told after signing in, and taken back before leaving', (
      tester,
    ) async {
      await openApp(tester);
      expect(phone.push.asked, 0, reason: 'nobody is signed in');
      await phone.signIn();
      await settle(tester);
      expect(devices(), ['POST devices']);
      expect(
        phone.server.requests
            .firstWhere((r) => r.path == EndPoint.devices)
            .data,
        {'provider': 'fcm', 'platform': 'android', 'token': 'a:1'},
      );
      unawaited(getIt<AccountRepository>().logout());
      await settle(tester);
      expect(devices().last, 'DELETE a%3A1');
      expect(phone.paths.last, EndPoint.logout);
      expect(phone.push.forgotten, 1);
      await closeApp(tester);
    });

    testWidgets('a session the server ended leaves no address behind', (
      tester,
    ) async {
      await phone.signIn();
      await openApp(tester);
      await phone.session.end();
      await settle(tester);
      expect(phone.push.forgotten, 1);
      await closeApp(tester);
    });
  });

  group('a pressed notification', () {
    Future<void> pressed(WidgetTester tester, Map<String, String> data) async {
      phone.push.pressed.add(PushMessage(data: data));
      await settle(tester);
    }

    testWidgets('opens the part of the child it is about, and is read', (
      tester,
    ) async {
      await phone.signIn();
      await openApp(tester);
      await pressed(tester, {
        'kind': 'recitation',
        'event_id': '3',
        'student_id': '1',
      });
      expect(phone.paths, contains(EndPoint.readEvent(3)));
      expect(phone.paths, contains(EndPoint.recitations(1)));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a message or a summary opens the news, from any page', (
      tester,
    ) async {
      await phone.signIn();
      await openApp(tester);
      for (final data in [
        {'kind': 'announcement', 'event_id': '6', 'student_id': '1'},
        {'kind': 'summary', 'count': '3', 'student_id': '1'},
      ]) {
        await press(tester, 'أبنائي');
        await press(tester, 'أنس الخطيب');
        await pressed(tester, data);
        expect(find.text('أحسن أنس الخطيب'), findsOneWidget, reason: '$data');
      }
      await closeApp(tester);
    });

    testWidgets('does nothing at the sign-in screen', (tester) async {
      await openApp(tester);
      await pressed(tester, {'kind': 'absence', 'student_id': '1'});
      expect(find.text('رقم الهاتف'), findsOneWidget);
      expect(phone.paths, isEmpty);
      await closeApp(tester);
    });

    testWidgets('one that comes while the app is open can be opened', (
      tester,
    ) async {
      await phone.signIn();
      await openApp(tester);
      phone.push.arriving.add(
        const PushMessage(
          title: 'غياب أنس الخطيب',
          data: {'kind': 'absence', 'event_id': '1', 'student_id': '1'},
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('غياب أنس الخطيب'), findsOneWidget);
      await tester.tap(find.text('فتح'));
      await settle(tester);
      expect(phone.paths, contains(EndPoint.attendance(1)));
      await closeApp(tester);
    });
  });

  group('what rings', () {
    Future<void> open(WidgetTester tester) async {
      await phone.signIn();
      await openApp(tester);
      await press(tester, 'الإعدادات');
      await press(tester, 'الإشعارات');
    }

    testWidgets('a switch moves at once and sends only itself', (tester) async {
      await open(tester);
      expect(ring(tester, 'تعديلات النقاط').value, isFalse);
      await press(tester, 'التسميع');
      expect(ring(tester, 'التسميع').value, isFalse);
      expect(phone.server.requests.last.data, {'recitations': false});
      await closeApp(tester);
    });

    testWidgets('and moves back when the server did not take it', (
      tester,
    ) async {
      await open(tester);
      phone.server.answer = offline;
      await press(tester, 'التسميع');
      expect(ring(tester, 'التسميع').value, isTrue);
      await closeApp(tester);
    });

    testWidgets('says when the phone itself is silent', (tester) async {
      phone.push.silenced = true;
      await open(tester);
      expect(find.textContaining('متوقفة في إعدادات هاتفك'), findsOneWidget);
      await closeApp(tester);
    });

    test('two quick changes both arrive, in order', () async {
      await phone.signIn();
      final cubit = PreferencesCubit(getIt());
      addTearDown(cubit.close);
      await cubit.load();
      await Future.wait([
        cubit.change(RingFor.points, on: true),
        cubit.change(RingFor.points, on: false),
      ]);
      expect(cubit.state.data, isNot(contains(RingFor.points)));
      expect(
        [
          for (final r in phone.server.requests)
            if (r.method == 'PUT') r.data,
        ],
        [
          {'points': true},
          {'points': false},
        ],
      );
    });
  });
}
