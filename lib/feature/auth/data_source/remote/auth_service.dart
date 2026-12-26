import 'package:dartz/dartz.dart';
import 'package:masjid/core/network/api/end_point.dart';
import 'package:masjid/feature/auth/data_source/model/auth_response_model.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';

abstract class AuthService {
  Future<Either<Failure, AuthResponseModel>> login({
    required String username,
    required String password,
    String? deviceName,
  });

  Future<Either<Failure, MeResponseModel>> getMe();

  Future<Either<Failure, String>> logout();
}

class AuthServiceImpl implements AuthService {
  final ApiConsumer apiConsumer;

  AuthServiceImpl({required this.apiConsumer});

  @override
  Future<Either<Failure, AuthResponseModel>> login({
    required String username,
    required String password,
    String? deviceName,
  }) async {
    try {
      final response = await apiConsumer.post(
        EndPoint.login,
        data: {
          'username': username,
          'password': password,
          'device_name': deviceName ?? 'mobile_device',
        },
      );
      return Right(AuthResponseModel.fromJson(response));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, MeResponseModel>> getMe() async {
    try {
      final response = await apiConsumer.get(EndPoint.me);
      return Right(MeResponseModel.fromJson(response));
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }

  @override
  Future<Either<Failure, String>> logout() async {
    try {
      final response = await apiConsumer.post(EndPoint.logout);
      final message =
          response['data']?['message'] as String? ?? 'تم تسجيل الخروج';
      return Right(message);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}
