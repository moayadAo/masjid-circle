// // circle_recitations_state.dart

//   const CircleRecitationsState({
//     this.status = CircleRecitationsStatus.initial,
//     this.items = const [],
//     this.pagination,
//     this.errorMessage,
//     this.fromDate,
//     this.toDate,
//   });

import 'package:masjid/feature/circles/data_source/model/circle_recitation_model.dart';
import 'package:masjid/shared/models/pagination_model.dart';

abstract class CircleRecitationsState {}

class CircleRecitationsInitialState extends CircleRecitationsState {}

class CircleRecitationsLoadingState extends CircleRecitationsState {}

class CircleRecitationsLoadMoreState extends CircleRecitationsState {
  final List<CircleRecitationModel> currentItems;
  CircleRecitationsLoadMoreState({required this.currentItems});
}

class CircleRecitationsSuccessState extends CircleRecitationsState {
  final List<CircleRecitationModel> items;
  final PaginationMeta pagination;
  CircleRecitationsSuccessState({
    required this.items,
    required this.pagination,
  });
}

class CircleRecitationsFailureState extends CircleRecitationsState {
  final String errMessage;
  CircleRecitationsFailureState({required this.errMessage});
}
