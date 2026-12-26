import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_core/format/arabic_format.dart';

void main() {
  test('counts are said as Arabic says them', () {
    String days(int n) =>
        arabicCount(n, one: 'يوم', two: 'يومان', few: 'أيام', many: 'يومًا');
    expect([1, 2, 3, 10, 11, 100, 103].map(days), [
      'يوم',
      'يومان',
      '3 أيام',
      '10 أيام',
      '11 يومًا',
      '100 يومًا',
      '103 أيام',
    ]);
  });

  test('how long ago', () {
    final now = DateTime(2026, 12, 24, 14);
    String ago(Duration d) => agoLabel(now.subtract(d), now);
    expect(ago(const Duration(seconds: 20)), 'الآن');
    expect(ago(const Duration(minutes: 5)), 'قبل 5 دقائق');
    expect(ago(const Duration(hours: 2)), 'قبل ساعتين');
    expect(ago(const Duration(days: 1)), 'قبل يوم');
  });

  test('a date is the phone\'s own day', () {
    expect(isoDate(DateTime(2026, 1, 5, 0, 30)), '2026-01-05');
  });
}
