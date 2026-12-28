import 'package:dartz/dartz.dart';
import 'package:masjid_core/app_info/app_info.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/push/push_registration.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/core/guardian_session.dart';

/// The phones that ring for this parent.
class DevicesRepository implements PushAccount {
  DevicesRepository({required this.api, required this.guardian});

  final ApiConsumer api;
  final GuardianSession guardian;

  @override
  String? get session => guardian.token;

  @override
  bool get wantsPush => guardian.blockedBecause == null;

  @override
  Future<Either<Failure, Unit>> addDevice(String token) => _try(
    () => api.post(
      EndPoint.devices,
      data: {'provider': 'fcm', 'platform': AppInfo.platform, 'token': token},
    ),
  );

  @override
  Future<Either<Failure, Unit>> removeDevice(String token) =>
      _try(() => api.delete(EndPoint.device(token)));

  Future<Either<Failure, Unit>> _try(Future<Object?> Function() ask) async {
    try {
      await ask();
      return const Right(unit);
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}
