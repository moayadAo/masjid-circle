import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/core/guardian_session.dart';

import 'app.dart';

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(Tab, label));
  await settle(tester);
}

Future<void> _child(WidgetTester tester) => press(tester, 'أنس الخطيب');

/// Every screen, and how a parent gets there.
final screens = <String, Future<void> Function(WidgetTester tester)>{
  'signing in': (_) async {},
  'creating an account': (tester) => press(tester, 'إنشاء حساب برمز الربط'),
  'creating an account, filled in': (tester) async {
    await press(tester, 'إنشاء حساب برمز الربط');
    await type(tester, 'أو اكتب الرمز', 'ABCD-2345');
    await press(tester, 'الأم');
    await type(tester, 'اسمك', 'أم أنس');
    await type(tester, 'رقم الهاتف', '0991234567');
    await type(tester, 'كلمة مرور جديدة', 'secret-123');
  },
  'creating an account, wrong': (tester) async {
    await press(tester, 'إنشاء حساب برمز الربط');
    await press(tester, 'إنشاء الحساب');
  },
  'my children': (_) async {},
  'adding a child': (tester) => press(tester, 'إضافة ابن'),
  'summary': _child,
  'attendance': (tester) async {
    await _child(tester);
    await _tab(tester, 'الحضور');
  },
  'recitations': (tester) async {
    await _child(tester);
    await _tab(tester, 'التسميع');
  },
  'exams': (tester) async {
    await _child(tester);
    await _tab(tester, 'الاختبارات');
  },
  'points': (tester) async {
    await _child(tester);
    await _tab(tester, 'النقاط');
  },
  'news': (tester) => press(tester, 'المستجدات'),
  'settings': (tester) => press(tester, 'الإعدادات'),
  'choosing what rings': (tester) async {
    await press(tester, 'الإعدادات');
    await press(tester, 'الإشعارات');
  },
  'deleting the account': (tester) async {
    await press(tester, 'الإعدادات');
    await press(tester, 'حذف الحساب');
  },
  'account stopped': (tester) async {
    getIt<GuardianSession>().block('هذا الحساب موقوف. تواصل مع إدارة المسجد.');
    await settle(tester);
  },
};

Future<void> showScreen(
  WidgetTester tester,
  String name, {
  Answer answer = recorded,
  Size size = const Size(412, 915),
  double textScale = 1,
  bool dark = false,
}) async {
  final phone = ParentPhone(answer: answer);
  if (!name.startsWith('signing in') && !name.startsWith('creating')) {
    await phone.signIn();
  }
  await openApp(tester, size: size, textScale: textScale, dark: dark);
  await screens[name]!(tester);
}
