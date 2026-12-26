import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/routing/app_router.dart';

import 'support/app.dart';

/// What the phone sends when a link is opened while the app runs.
Future<void> _openLink(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': link, 'state': null}),
    ),
    (_) {},
  );
  await settle(tester);
}

void main() {
  const card = 'masjidparents://link?code=ABCD2345';

  test('who may see which page', () async {
    final phone = ParentPhone();
    String? go(String to) => redirectFor(phone.session, Uri.parse(to));

    expect(go('/'), '/login');
    expect(go('/child/1'), '/login');
    expect(go('/login'), isNull);
    expect(go('/register'), isNull);
    expect(go(card), '/register?code=ABCD2345');
    expect(go('/?code=ABCD2345'), '/register?code=ABCD2345');

    await phone.signIn();
    expect(go('/'), isNull);
    expect(go('/child/1?tab=exams'), isNull);
    expect(go('/login'), '/');
    expect(go('/login?code=ABCD2345'), '/link?code=ABCD2345');
    expect(go('/register?code=ABCD2345'), '/');
    expect(go('/link?code=ABCD2345'), isNull);
    expect(go(card), '/link?code=ABCD2345');
    expect(go('/?code=ABCD2345'), '/link?code=ABCD2345');
    expect(go('/blocked'), '/');

    phone.session.block('موقوف');
    expect(go('/'), '/blocked');
    expect(go(card), '/blocked');
    expect(go('/blocked'), isNull);
  });

  testWidgets('a card opens the app with its code', (tester) async {
    ParentPhone();
    tester.platformDispatcher.defaultRouteNameTestValue = card;
    await openApp(tester);
    expect(find.text('إنشاء حساب'), findsOneWidget);
    expect(find.text('ABCD2345'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a card scanned by the camera while the app is open', (
    tester,
  ) async {
    ParentPhone();
    await openApp(tester);
    await _openLink(tester, card);
    expect(find.text('ABCD2345'), findsOneWidget);
    await _openLink(tester, 'masjidparents://link?code=WXYZ6789');
    expect(find.text('WXYZ6789'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a card for a second child', (tester) async {
    final phone = ParentPhone();
    await phone.signIn();
    await openApp(tester);
    await _openLink(tester, card);
    expect(find.text('ABCD2345'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('أنس الخطيب'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('when the session ends, sign-in says why', (tester) async {
    final phone = ParentPhone();
    await phone.signIn();
    await openApp(tester);
    phone.server.answer = (_) async => FakeServer.error(401, 'انتهت الجلسة');
    await press(tester, 'أنس الخطيب');
    expect(find.text('انتهت الجلسة. سجّل الدخول مرة أخرى.'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('a stopped account waits until it works again', (tester) async {
    final phone = ParentPhone(answer: (_) async => refused(403, 'disabled'));
    await phone.signIn();
    await openApp(tester);
    expect(find.text('لا يمكنك استخدام التطبيق الآن'), findsOneWidget);
    expect(find.textContaining('هذا الحساب موقوف'), findsOneWidget);
    phone.server.answer = recorded;
    await press(tester, 'إعادة المحاولة');
    expect(find.text('أبنائي'), findsWidgets);
    await closeApp(tester);
  });

  testWidgets('coming back to the app brings everything up to date', (
    tester,
  ) async {
    final phone = ParentPhone();
    await phone.signIn();
    await openApp(tester);
    phone.server.requests.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(phone.paths, hasLength(2));
    await closeApp(tester);
  });

  testWidgets('signing out asks first, then forgets everything', (
    tester,
  ) async {
    final phone = ParentPhone();
    await phone.signIn();
    await openApp(tester);
    await press(tester, 'الإعدادات');
    expect(find.text('أبو أنس'), findsOneWidget);
    await press(tester, 'تسجيل الخروج');
    await press(tester, 'إلغاء');
    expect(phone.session.isSignedIn, isTrue);
    await press(tester, 'تسجيل الخروج');
    await press(tester, 'خروج');
    expect(phone.session.isSignedIn, isFalse);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    expect(getIt<ChildrenCubit>().state.data, isNull);
    expect(getIt<FeedRepository>().unread.value, 0);
    await closeApp(tester);
  });
}
