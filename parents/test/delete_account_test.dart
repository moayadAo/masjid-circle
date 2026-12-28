import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_parents/core/end_point.dart';

import 'support/app.dart';

const _label = 'كلمة المرور، للتأكد أنك صاحب الحساب';

void main() {
  late ParentPhone phone;

  Future<void> open(WidgetTester tester, {Answer answer = recorded}) async {
    phone = ParentPhone(answer: answer)..push.address = 'a';
    await phone.signIn();
    await openApp(tester);
    await press(tester, 'الإعدادات');
    await press(tester, 'حذف الحساب');
  }

  Future<void> delete(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(AppButton));
    await tester.tap(find.widgetWithText(AppButton, 'حذف حسابي نهائيًا'));
    await settle(tester);
  }

  testWidgets('says what is lost, then forgets everything', (tester) async {
    await open(tester);
    expect(find.textContaining('بطاقة ربط جديدة'), findsOneWidget);
    await type(tester, _label, 'secret-123');
    await delete(tester);
    expect(
      phone.server.requests
          .singleWhere((r) => r.path == EndPoint.deleteAccount)
          .data,
      {'password': 'secret-123'},
    );
    expect(phone.session.isSignedIn, isFalse);
    expect(phone.vault.token, isNull);
    expect(phone.push.forgotten, 1);
    expect(find.text('حُذف حسابك وبياناتك.'), findsOneWidget);
    expect(find.text('رقم الهاتف'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('without the password nothing is asked of the server', (
    tester,
  ) async {
    await open(tester);
    await delete(tester);
    expect(find.text('اكتب كلمة المرور.'), findsOneWidget);
    expect(phone.paths, isNot(contains(EndPoint.deleteAccount)));
    await closeApp(tester);
  });

  testWidgets('a wrong password is said under it, and the account stays', (
    tester,
  ) async {
    await open(
      tester,
      answer: except(
        '/delete-account',
        (_) async => refused(422, 'password_wrong'),
      ),
    );
    await type(tester, _label, 'wrong');
    await delete(tester);
    expect(find.text('كلمة المرور غير صحيحة.'), findsOneWidget);
    expect(phone.session.isSignedIn, isTrue);
    await closeApp(tester);
  });

  testWidgets('a lost answer says what may have happened', (tester) async {
    await open(tester, answer: except('/delete-account', timeout));
    await type(tester, _label, 'secret-123');
    await delete(tester);
    expect(find.textContaining('وربما حُذف حسابك'), findsOneWidget);
    expect(phone.session.isSignedIn, isTrue);
    await closeApp(tester);
  });

  testWidgets('the privacy policy opens in the browser', (tester) async {
    phone = ParentPhone();
    await phone.signIn();
    await openApp(tester);
    await press(tester, 'الإعدادات');
    await press(tester, 'سياسة الخصوصية');
    expect(phone.opened.single.path, '/privacy/parents');
    await closeApp(tester);
  });
}
