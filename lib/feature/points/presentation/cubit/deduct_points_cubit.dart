import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:masjid/feature/points/data/model/deductions.dart';
import 'package:masjid/feature/points/data/model/points_reason.dart';
import 'package:masjid/feature/points/data/remote/deductions_service.dart';
import 'package:masjid/feature/points/presentation/cubit/points_form_cubit.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/remote/remote_cubit.dart';

typedef DeductionPreviewCubit = RemoteCubit<DeductionPreview>;

/// Deducts points from one student.
class DeductPointsCubit extends PointsFormCubit<Deduction> {
  DeductPointsCubit({
    required this.service,
    required this.preview,
    required this.studentId,
    required this.circleId,
    super.key,
  });

  final DeductionsService service;
  final DeductionPreviewCubit preview;
  final int studentId;
  final int circleId;

  @override
  int get max => preview.state.data?.maxAllowed ?? 0;

  @override
  Future<Either<Failure, Deduction>> send(
    PointsInput input,
    String clientUuid,
  ) => service.deduct(
    studentId: studentId,
    circleId: circleId,
    input: input,
    clientUuid: clientUuid,
  );

  @override
  void onRefused() => preview.load();
}

/// Takes one deduction back, while its minutes last.
class UndoDeductionCubit extends RemoteCubit<int> {
  UndoDeductionCubit({
    required DeductionsService service,
    required int deductionId,
    required Duration window,
  }) : super(() => service.undo(deductionId)) {
    _deadline = Timer(window, () {
      if (!isClosed) {
        emit(RemoteState(data: state.data, loading: state.loading));
      }
    });
  }

  late final Timer _deadline;

  bool get inTime => _deadline.isActive;

  @override
  Future<void> close() {
    _deadline.cancel();
    return super.close();
  }
}
