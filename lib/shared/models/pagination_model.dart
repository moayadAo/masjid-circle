class PaginationMeta {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;
  final int? pagesCount;

  const PaginationMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
    required this.pagesCount,
  });

  /// Reads the paging of a whole answer. Most lists put it in
  /// `meta.pagination`, some directly in `meta`. Without any, there is one page.
  factory PaginationMeta.of(Map<String, dynamic> response) {
    final meta = response['meta'];
    final map = meta is Map<String, dynamic> ? meta : const <String, dynamic>{};
    final paging = map['pagination'];
    final source = paging is Map<String, dynamic> ? paging : map;
    if (source['current_page'] == null) {
      final count = (response['data'] as List?)?.length ?? 0;
      return PaginationMeta(
        currentPage: 1,
        perPage: count,
        total: count,
        lastPage: 1,
        pagesCount: 1,
      );
    }
    return PaginationMeta.fromJson(source);
  }

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      currentPage: json['current_page'] as int,
      perPage: json['per_page'] as int,
      total: json['total'] as int,
      lastPage: json['last_page'] as int,
      pagesCount: json['pages_count'] != null
          ? json['pages_count'] as int
          : null,
    );
  }

  bool get hasNextPage => currentPage < lastPage;
}

class PaginatedResult<T> {
  final List<T> items;
  final PaginationMeta meta;

  const PaginatedResult({required this.items, required this.meta});
}
