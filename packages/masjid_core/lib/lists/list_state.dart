import 'package:flutter/foundation.dart';
import 'package:masjid_core/error/failure.dart';

/// The state of any list on screen.
@immutable
class ListState<T> {
  const ListState({
    this.items,
    this.loading = false,
    this.loadingMore = false,
    this.hasNext = false,
    this.failure,
  });

  /// Null until something is known, which is not the same as an empty list.
  final List<T>? items;
  final bool loading;
  final bool loadingMore;
  final bool hasNext;

  /// Why the last load failed. [items] may still hold the local copy.
  final Failure? failure;

  ListState<T> copyWith({
    List<T>? items,
    bool? loading,
    bool? loadingMore,
    bool? hasNext,
    Failure? Function()? failure,
  }) => ListState(
    items: items ?? this.items,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    hasNext: hasNext ?? this.hasNext,
    failure: failure == null ? this.failure : failure(),
  );
}
