// // circle_recitations_cubit.dart

//   // ── Load first page ───────────────────────────────────────────────────

//     final response = await service.getCircleRecitations(
//       circleId: circleId,
//       page: 1,
//       perPage: _perPage,
//       fromDate: state.fromDate,
//       toDate: state.toDate,
//     );

//   // ── Load next page (pagination) ───────────────────────────────────────

//     final response = await service.getCircleRecitations(
//       circleId: circleId,
//       page: nextPage,
//       perPage: _perPage,
//       fromDate: state.fromDate,
//       toDate: state.toDate,
//     );

//   // ── Filters ──────────────────────────────────────────────────────────

// circle_recitations_cubit.dart

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/circles/data_source/model/circle_recitation_model.dart';
import 'package:masjid/feature/circles/data_source/remote/circle_recitations_service.dart';

import 'circle_recitations_state.dart';

class CircleRecitationsCubit extends Cubit<CircleRecitationsState> {
  final CircleRecitationsService service;
  bool _isLoadingMore = false;

  CircleRecitationsCubit({required this.service})
    : super(CircleRecitationsInitialState());

  final List<CircleRecitationModel> _items = [];
  int _currentPage = 1;
  bool _hasNextPage = true;
  int? _circleId;

  String? _fromDate;
  String? _toDate;

  String? get fromDate => _fromDate;
  String? get toDate => _toDate;
  bool get hasActiveFilter => _fromDate != null || _toDate != null;
  int? get circleId => _circleId;

  // ── Load first page ───────────────────────────────────────

  Future<void> loadRecitations({required int circleId}) async {
    _circleId = circleId;
    _items.clear();
    _currentPage = 1;
    _hasNextPage = true;

    emit(CircleRecitationsLoadingState());

    final result = await service.getCircleRecitations(
      circleId: circleId,
      page: _currentPage,
      fromDate: _fromDate,
      toDate: _toDate,
    );

    result.fold(
      (failure) =>
          emit(CircleRecitationsFailureState(errMessage: failure.message)),
      (data) {
        _items.addAll(data.items);

        _hasNextPage = data.pagination.hasNextPage;
        emit(
          CircleRecitationsSuccessState(
            items: List.from(_items),
            pagination: data.pagination,
          ),
        );
      },
    );
  }

  // ── Load next page ───────────────────────────────────────

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasNextPage || _circleId == null) return;
    _isLoadingMore = true;
    emit(CircleRecitationsLoadMoreState(currentItems: List.from(_items)));

    _currentPage++;
    final result = await service.getCircleRecitations(
      circleId: _circleId!,
      page: _currentPage,
      fromDate: _fromDate,
      toDate: _toDate,
    );

    result.fold(
      (failure) {
        _currentPage--; // rollback
        emit(CircleRecitationsFailureState(errMessage: failure.message));
      },
      (data) {
        _items.addAll(data.items);
        _hasNextPage = data.pagination.hasNextPage;
        emit(
          CircleRecitationsSuccessState(
            items: List.from(_items),
            pagination: data.pagination,
          ),
        );
      },
    );
    _isLoadingMore = false;
  }

  // ── Filters ──────────────────────────────────────────────

  Future<void> applyFilter({String? fromDate, String? toDate}) async {
    _fromDate = fromDate;
    _toDate = toDate;
    if (_circleId != null) {
      await loadRecitations(circleId: _circleId!);
    }
  }

  Future<void> clearFilter() async {
    _fromDate = null;
    _toDate = null;
    if (_circleId != null) {
      await loadRecitations(circleId: _circleId!);
    }
  }
}
