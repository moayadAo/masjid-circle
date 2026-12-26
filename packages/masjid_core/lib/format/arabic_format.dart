/// `5` and the words for a thing, as Arabic says it:
/// «دقيقة واحدة»، «دقيقتان»، «5 دقائق»، «15 دقيقة».
String arabicCount(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  if (n == 1) return one;
  if (n == 2) return two;
  final tail = n % 100;
  return tail >= 3 && tail <= 10 ? '$n $few' : '$n $many';
}

/// «5 نقاط»
String pointsCount(int points) => arabicCount(
  points,
  one: 'نقطة واحدة',
  two: 'نقطتان',
  few: 'نقاط',
  many: 'نقطة',
);

/// «قبل 5 دقائق»
String agoLabel(DateTime time, DateTime now) {
  final passed = now.difference(time);
  if (passed.inMinutes < 1) return 'الآن';
  if (passed.inHours < 1) {
    return 'قبل ${arabicCount(passed.inMinutes, one: 'دقيقة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')}';
  }
  if (passed.inDays < 1) {
    return 'قبل ${arabicCount(passed.inHours, one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة')}';
  }
  return 'قبل ${arabicCount(passed.inDays, one: 'يوم', two: 'يومين', few: 'أيام', many: 'يومًا')}';
}

/// `yyyy-MM-dd` of the phone's own day, never converted to UTC.
String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Keeps a date, a mark or a percentage in its own order inside Arabic text.
/// Without it `92 / 100` after an Arabic word is shown as «100 / 92».
String ltr(String text) => '\u2066$text\u2069';
