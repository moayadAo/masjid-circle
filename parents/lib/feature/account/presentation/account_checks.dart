import 'package:masjid_parents/feature/account/data/guardian.dart';
import 'package:masjid_parents/feature/account/data/link_code.dart';
import 'package:masjid_parents/shared/latin_digits.dart';

/// The server's own rules, checked before asking it: it allows only a few
/// tries an hour with a code, and a short password would use one up.
abstract final class AccountChecks {
  static String? code(String text) => LinkCode.parse(text) == null
      ? 'الرمز 8 أحرف وأرقام إنجليزية، كما هو على البطاقة.'
      : null;

  static String? name(String text) =>
      text.trim().length < 2 ? 'اكتب اسمك.' : null;

  static String? phone(String text) =>
      RegExp(r'^\+?[0-9\s\-]{6,20}$').hasMatch(latinDigits(text.trim()))
      ? null
      : 'اكتب رقم هاتف صحيحًا.';

  static String? newPassword(String text) =>
      text.length < 8 ? 'كلمة المرور 8 أحرف على الأقل.' : null;

  static String? relationship(Relationship? value) =>
      value == null ? 'اختر صلتك بالطالب.' : null;

  /// Only the inputs that are wrong.
  static Map<String, String> wrong(Map<String, String?> checks) => {
    for (final MapEntry(:key, :value) in checks.entries) key: ?value,
  };
}
