import 'package:masjid_core/format/arabic_format.dart';

const _weekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// «اليوم»، «أمس»، «الأربعاء 23/12», and the year when it is another one.
/// [day] is `yyyy-MM-dd` in the mosque's time.
String dayLabel(String day, DateTime now) {
  final date = DateTime.tryParse(day);
  if (date == null) return day;
  if (day == isoDate(now)) return 'اليوم';
  if (day == isoDate(DateTime(now.year, now.month, now.day - 1))) return 'أمس';
  final year = date.year == now.year ? '' : '/${date.year}';
  return '${_weekdays[date.weekday - 1]} ${ltr('${date.day}/${date.month}$year')}';
}

const _months = [
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

/// «20 آذار 2014», for a day that is far away, like a birthday.
String writtenDate(String day) {
  final date = DateTime.tryParse(day);
  return date == null
      ? day
      : '${date.day} ${_months[date.month - 1]} ${date.year}';
}
