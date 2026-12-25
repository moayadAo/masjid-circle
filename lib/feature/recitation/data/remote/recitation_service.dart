// recitation_service.dart
import 'package:dartz/dartz.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/network/api/api_consumer.dart';
import 'package:masjid/core/network/api/end_point.dart';

import '../models/student_lookup_model.dart';

/// NOTE: add the following constant inside core/network/api/end_point.dart
/// static String studentLookup = "${api}mobile/v1/students/lookup";

abstract class RecitationService {
  /// Lookup a student by his QR / public code (used for both
  /// QR scan and manual student-id entry).
  Future<Either<Failure, StudentLookupModel>> lookupStudentByCode({
    required String publicCode,
  });
}

class RecitationServiceImpl implements RecitationService {
  final ApiConsumer apiConsumer;

  RecitationServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, StudentLookupModel>> lookupStudentByCode({
    required String publicCode,
  }) async {
    try {
      final response = await apiConsumer.get(
        EndPoint.studentLookup,
        queryParameter: {'public_code': publicCode},
      );

      return Right(
        StudentLookupModel.fromJson(response['data'] as Map<String, dynamic>),
      );
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}
