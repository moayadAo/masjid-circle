import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_parents/core/device_id.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/account_repository.dart';
import 'package:masjid_parents/feature/account/data/link_code.dart';
import 'package:masjid_parents/feature/account/presentation/account_checks.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';

import 'support/app.dart';

Future<void> _fillIn(
  WidgetTester tester, {
  String code = 'abcd-2345',
  String password = 'secret-123',
}) async {
  await type(tester, 'أو اكتب الرمز', code);
  await press(tester, 'الأب');
  await type(tester, 'اسمك', 'أبو عمر');
  await type(tester, 'رقم الهاتف', '٠٩٩٧٦٥٤٣٢١');
  await type(tester, 'كلمة مرور جديدة', password);
}

Future<void> _openRegister(WidgetTester tester) async {
  await openApp(tester, size: const Size(360, 640));
  await press(tester, 'إنشاء حساب برمز الربط');
}

void main() {
  group('a link code', () {
    for (final (text, code) in [
      ('ABCD2345', 'ABCD2345'),
      (' abcd-2345 ', 'ABCD2345'),
      ('ABCD 2345', 'ABCD2345'),
      ('abcd٢٣٤٥', 'ABCD2345'),
      ('masjidparents://link?code=ABCD2345', 'ABCD2345'),
      ('masjidparents://link?code=abcd-2345', 'ABCD2345'),
      ('masjidparents://link', null),
      ('https://example.com/', null),
      ('STU-ANAS0001', null),
      ('ABCD234', null),
      ('ABCD2340', null),
      ('', null),
    ]) {
      test('"$text" is ${code ?? 'none'}', () {
        expect(LinkCode.parse(text), code);
      });
    }
  });

  test('phones are checked as the server does', () {
    for (final (phone, good) in [
      ('0991234567', true),
      ('+963 991 234 567', true),
      ('٠٩٩١٢٣٤٥٦٧', true),
      ('12345', false),
      ('099-abc', false),
      ('', false),
    ]) {
      expect(AccountChecks.phone(phone) == null, good, reason: phone);
    }
  });

  group('the session', () {
    test('is there again after a restart', () async {
      final phone = ParentPhone();
      await phone.signIn();
      final again = GuardianSession(
        settings: phone.settings,
        vault: phone.vault,
      );
      await again.init();
      expect(again.token, 'tok');
      expect(again.guardian!.name, 'أبو أنس');
      expect(again.guardian!.mosque, 'مسجد الزهراء');
    });

    test('a token of an earlier installation is thrown away', () async {
      final phone = ParentPhone();
      phone.vault.token = 'old';
      await phone.session.init();
      expect(phone.session.isSignedIn, isFalse);
      expect(phone.vault.token, isNull);
    });

    test('401 forgets the token', () async {
      final phone = ParentPhone(
        answer: (_) async => FakeServer.error(401, 'انتهت الجلسة'),
      );
      await phone.signIn();
      await expectLater(
        getIt<ApiConsumer>().get(EndPoint.children),
        throwsA(isA<SessionExpiredFailure>()),
      );
      expect(phone.session.isSignedIn, isFalse);
      expect(phone.vault.token, isNull);
    });

    test('signing out works without a connection', () async {
      final phone = ParentPhone(answer: offline);
      await phone.signIn();
      await getIt<AccountRepository>().logout();
      expect(phone.session.isSignedIn, isFalse);
      expect(phone.settings.values, isEmpty);
    });

    test('nothing of one account is left for the next', () async {
      final phone = ParentPhone();
      await phone.signIn();
      await getIt<ChildrenCubit>().load();
      expect(getIt<ChildrenCubit>().state.data, hasLength(1));
      await phone.session.end();
      expect(getIt<ChildrenCubit>().state.data, isNull);
    });

    test('the phone keeps its id, also after signing out', () async {
      final phone = ParentPhone();
      final id = await deviceId(phone.settings);
      await phone.signIn();
      await phone.session.end();
      expect(await deviceId(phone.settings), id);
      await getIt<AccountRepository>().login(phone: '1', password: '2');
      expect(phone.server.requests.last.headers['X-Device-Id'], 'phone-1');
    });
  });

  group('creating an account', () {
    testWidgets('sends what the server expects and shows the children', (
      tester,
    ) async {
      final phone = ParentPhone();
      await _openRegister(tester);
      await _fillIn(tester);
      await press(tester, 'إنشاء الحساب');
      final sent = phone.server.requests.firstWhere(
        (r) => r.path == EndPoint.register,
      );
      expect(sent.data, {
        'code': 'ABCD2345',
        'name': 'أبو عمر',
        'phone': '0997654321',
        'password': 'secret-123',
        'relationship': 'father',
      });
      expect(find.text('أنس الخطيب'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('says everything that is missing without asking the server', (
      tester,
    ) async {
      final phone = ParentPhone();
      await _openRegister(tester);
      await press(tester, 'إنشاء الحساب');
      for (final text in [
        'الرمز 8 أحرف وأرقام إنجليزية، كما هو على البطاقة.',
        'اختر صلتك بالطالب.',
        'اكتب اسمك.',
        'اكتب رقم هاتف صحيحًا.',
        'كلمة المرور 8 أحرف على الأقل.',
      ]) {
        expect(find.text(text, skipOffstage: false), findsOneWidget);
      }
      expect(phone.server.requests, isEmpty);
      // The first of them is in sight, not above the edge.
      expect(
        tester.getTopLeft(find.textContaining('الرمز 8 أحرف')).dy,
        greaterThan(0),
      );
      await closeApp(tester);
    });

    testWidgets('a refused code is said under it and the form stays', (
      tester,
    ) async {
      ParentPhone(
        answer: except(
          '/auth/register',
          (_) async => refused(422, 'code_invalid'),
        ),
      );
      await _openRegister(tester);
      await _fillIn(tester);
      await press(tester, 'إنشاء الحساب');
      expect(
        find.textContaining('رمز الربط غير صالح', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('أبو عمر', skipOffstage: false), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a known phone signs in, and the card is not lost', (
      tester,
    ) async {
      ParentPhone(
        answer: except(
          '/auth/register',
          (_) async => refused(422, 'phone_taken'),
        ),
      );
      await _openRegister(tester);
      await _fillIn(tester);
      await press(tester, 'إنشاء الحساب');
      expect(
        find.textContaining('رقم الهاتف مسجّل', skipOffstage: false),
        findsOneWidget,
      );
      await press(tester, 'لدي حساب، تسجيل الدخول');
      await type(tester, 'رقم الهاتف', '0997654321');
      await type(tester, 'كلمة المرور', 'secret-123');
      await tester.tap(find.widgetWithText(AppButton, 'تسجيل الدخول'));
      await settle(tester);
      expect(find.text('إضافة ابن'), findsOneWidget);
      expect(find.text('ABCD2345'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('after too many tries it says how long to wait', (
      tester,
    ) async {
      final phone = ParentPhone(
        answer: except('/auth/register', (_) async => refused(429, 'too_many')),
      );
      await _openRegister(tester);
      await _fillIn(tester);
      await press(tester, 'إنشاء الحساب');
      await press(tester, 'إنشاء الحساب');
      expect(phone.server.requests, hasLength(1));
      expect(
        find.textContaining('60 دقيقة', skipOffstage: false),
        findsOneWidget,
      );
      await closeApp(tester);
    });

    testWidgets('a lost answer sends to sign-in, not to a second try', (
      tester,
    ) async {
      ParentPhone(answer: except('/auth/register', timeout));
      await _openRegister(tester);
      await _fillIn(tester);
      await press(tester, 'إنشاء الحساب');
      expect(
        find.textContaining('جرّب تسجيل الدخول أولًا', skipOffstage: false),
        findsOneWidget,
      );
      await closeApp(tester);
    });
  });

  group('signing in', () {
    testWidgets('a wrong password is said, a right one opens the children', (
      tester,
    ) async {
      final phone = ParentPhone(
        answer: except(
          '/auth/login',
          (_) async => refused(422, 'login_failed'),
        ),
      );
      await openApp(tester);
      await type(tester, 'رقم الهاتف', '0991234567');
      await type(tester, 'كلمة المرور', 'wrong');
      await tester.tap(find.widgetWithText(AppButton, 'تسجيل الدخول'));
      await settle(tester);
      expect(find.text('رقم الهاتف أو كلمة المرور غير صحيحة.'), findsOneWidget);
      phone.server.answer = recorded;
      await tester.tap(find.widgetWithText(AppButton, 'تسجيل الدخول'));
      await settle(tester);
      expect(find.text('أنس الخطيب'), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a stopped account is told so', (tester) async {
      ParentPhone(
        answer: except('/auth/login', (_) async => refused(403, 'disabled')),
      );
      await openApp(tester);
      await type(tester, 'رقم الهاتف', '0991234567');
      await type(tester, 'كلمة المرور', 'secret-123');
      await tester.tap(find.widgetWithText(AppButton, 'تسجيل الدخول'));
      await settle(tester);
      expect(find.textContaining('هذا الحساب موقوف'), findsOneWidget);
      await closeApp(tester);
    });
  });
}
