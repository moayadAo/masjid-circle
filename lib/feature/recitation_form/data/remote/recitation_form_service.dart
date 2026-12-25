// recitation_service.dart
import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';

import '../models/recitation_input.dart';
import '../models/recitation_model.dart';

abstract class RecitationFormService {
  /// Saves a new recitation. Calling again with the same [clientUuid] returns
  /// the saved one instead of adding a second.
  Future<Either<Failure, RecitationModel>> createRecitation(
    RecitationInput input, {
    required String clientUuid,
  });
}

class RecitationFormServiceImpl implements RecitationFormService {
  final ApiConsumer apiConsumer;

  RecitationFormServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, RecitationModel>> createRecitation(
    RecitationInput input, {
    required String clientUuid,
  }) async {
    try {
      final response = await apiConsumer.post(
        EndPoint.recitations,
        data: {...input.toJson(), 'client_uuid': clientUuid},
        idempotencyKey: clientUuid,
      );

      return Right(
        RecitationModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}
