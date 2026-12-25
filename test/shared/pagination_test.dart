import 'package:flutter_test/flutter_test.dart';
import 'package:masjid/shared/models/pagination_model.dart';

void main() {
  const paging = {
    'current_page': 1,
    'last_page': 3,
    'per_page': 15,
    'total': 40,
  };

  test('reads both places the server puts paging in', () {
    for (final meta in [
      paging,
      {'pagination': paging},
    ]) {
      final result = PaginationMeta.of({'data': <Object>[], 'meta': meta});
      expect(result.hasNextPage, isTrue);
      expect(result.total, 40);
    }
  });

  test('an answer without paging is one complete page', () {
    // PHP sends an empty map as an empty list.
    final result = PaginationMeta.of({
      'data': [1, 2],
      'meta': <Object>[],
    });
    expect(result.hasNextPage, isFalse);
    expect(result.total, 2);
  });
}
