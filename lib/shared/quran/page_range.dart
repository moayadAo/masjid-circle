import 'package:flutter/foundation.dart';
import 'package:masjid/core/format/arabic_format.dart';

enum PageHalf {
  first('first', 'النصف الأول'),
  second('second', 'النصف الثاني');

  const PageHalf(this.wire, this.label);

  /// As the server names it.
  final String wire;
  final String label;

  static PageHalf? parse(Object? wire) =>
      values.where((half) => half.wire == wire).firstOrNull;
}

/// A recited stretch of the mushaf, to the half page. The same rules as
/// `PageRange` on the server.
///
/// A half is kept only where it changes something: starting at the first half
/// is starting at the page, and ending at the second is ending with it.
@immutable
class PageRange {
  const PageRange._(this.from, this.fromHalf, this.to, this.toHalf);

  factory PageRange(int from, int to, {PageHalf? fromHalf, PageHalf? toHalf}) =>
      PageRange._(
        from,
        fromHalf == PageHalf.second ? fromHalf : null,
        to,
        toHalf == PageHalf.first ? toHalf : null,
      );

  static const firstPage = 1;
  static const lastPage = 604;

  /// Juz 29 starts on page 562 of the Madinah mushaf, and juz 30 ends it. The
  /// server takes halves in these two only.
  static bool allowsHalf(int page) => page >= 562 && page <= lastPage;

  final int from;
  final int to;

  /// [PageHalf.second] or null.
  final PageHalf? fromHalf;

  /// [PageHalf.first] or null.
  final PageHalf? toHalf;

  bool get isOnePage => from == to;

  /// Counted in half pages: page p is p*2 and p*2+1.
  int get _start => from * 2 + (fromHalf == null ? 0 : 1);
  int get _end => to * 2 + (toHalf == null ? 1 : 0);

  bool get isValid => _start <= _end;

  double get pagesCount => (_end - _start + 1) / 2;

  /// The half recited when the whole range is half a page.
  PageHalf? get onlyHalf => isOnePage ? toHalf ?? fromHalf : null;

  /// The range with other pages. A half stays only where it still makes sense,
  /// and a start moved past the end takes the end along.
  PageRange withPages({int? from, int? to}) {
    final start = (from ?? this.from).clamp(firstPage, lastPage);
    var end = (to ?? this.to).clamp(firstPage, lastPage);
    if (to == null && end < start) end = start;
    final next = PageRange(
      start,
      end,
      fromHalf: allowsHalf(start) ? fromHalf : null,
      toHalf: allowsHalf(end) ? toHalf : null,
    );
    // Half of one page and half of the other can meet on the same page.
    return start == end && !next.isValid ? PageRange(start, end) : next;
  }

  PageRange withHalves({PageHalf? from, PageHalf? to}) =>
      PageRange(this.from, this.to, fromHalf: from, toHalf: to);

  /// Half of a single page, or all of it.
  PageRange withOnlyHalf(PageHalf? half) => withHalves(from: half, to: half);

  String get label => isOnePage
      ? 'صفحة ${_page(from, onlyHalf)}'
      : 'من صفحة ${_page(from, fromHalf)} إلى ${_page(to, toHalf)}';

  static String _page(int page, PageHalf? half) =>
      half == null ? '$page' : '$page (${half.label})';

  /// «صفحتان ونصف»
  String get countLabel {
    final whole = pagesCount.floor();
    final hasHalf = pagesCount != whole;
    if (whole == 0) return 'نصف صفحة';
    final pages = arabicCount(
      whole,
      one: 'صفحة واحدة',
      two: 'صفحتان',
      few: 'صفحات',
      many: 'صفحة',
    );
    return hasHalf ? '$pages ونصف' : pages;
  }

  @override
  bool operator ==(Object other) =>
      other is PageRange && other._start == _start && other._end == _end;

  @override
  int get hashCode => Object.hash(_start, _end);

  @override
  String toString() => 'PageRange($label)';
}
