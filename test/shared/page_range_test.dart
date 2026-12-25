import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/shared/quran/page_range.dart';

const _first = PageHalf.first;
const _second = PageHalf.second;

void main() {
  // The same cases as PageRange on the server.
  final counts = <(PageRange, double, String, String)>[
    (PageRange(5, 5), 1, 'صفحة 5', 'صفحة واحدة'),
    (PageRange(1, 3), 3, 'من صفحة 1 إلى 3', '3 صفحات'),
    (
      PageRange(590, 590, fromHalf: _first, toHalf: _first),
      0.5,
      'صفحة 590 (النصف الأول)',
      'نصف صفحة',
    ),
    (
      PageRange(590, 590, fromHalf: _second, toHalf: _second),
      0.5,
      'صفحة 590 (النصف الثاني)',
      'نصف صفحة',
    ),
    (
      PageRange(570, 571, fromHalf: _second, toHalf: _first),
      1,
      'من صفحة 570 (النصف الثاني) إلى 571 (النصف الأول)',
      'صفحة واحدة',
    ),
    (
      PageRange(570, 572, toHalf: _first),
      2.5,
      'من صفحة 570 إلى 572 (النصف الأول)',
      'صفحتان ونصف',
    ),
    // Halves that only restate the page edge change nothing.
    (
      PageRange(570, 572, fromHalf: _first, toHalf: _second),
      3,
      'من صفحة 570 إلى 572',
      '3 صفحات',
    ),
  ];
  for (final (range, count, label, countLabel) in counts) {
    test(label, () {
      expect(range.isValid, isTrue);
      expect(range.pagesCount, count);
      expect(range.label, label);
      expect(range.countLabel, countLabel);
    });
  }

  test('the end may not come before the start', () {
    expect(PageRange(6, 5).isValid, isFalse);
    expect(
      PageRange(570, 570, fromHalf: _second, toHalf: _first).isValid,
      isFalse,
    );
  });

  test('T2: a half goes when its page leaves juz 29 and 30', () {
    final half = PageRange(570, 570).withOnlyHalf(_second);
    expect(half.onlyHalf, _second);
    expect(half.withPages(from: 100, to: 100), PageRange(100, 100));
    expect(half.withPages(to: 580).fromHalf, _second);
    expect([561, 562, 604].map(PageRange.allowsHalf), [false, true, true]);
  });

  test('two halves that meet on one page make it whole', () {
    final range = PageRange(570, 571, fromHalf: _second, toHalf: _first);
    expect(range.withPages(to: 570), PageRange(570, 570));
  });

  test('moving the start past the end takes the end along', () {
    expect(PageRange(1, 1).withPages(from: 300), PageRange(300, 300));
    expect(PageRange(300, 300).withPages(to: 5).isValid, isFalse);
    expect(PageRange(604, 604).withPages(to: 700).to, 604);
  });
}
