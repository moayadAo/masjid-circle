import 'package:dartz/dartz.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/network/api/api_consumer.dart';
import 'package:masjid_core/push/push_registration.dart';
import 'package:masjid_parents/core/end_point.dart';
import 'package:masjid_parents/core/guardian_session.dart';
import 'package:masjid_parents/feature/account/data/guardian.dart';
import 'package:masjid_parents/feature/children/data/child.dart';

/// Signing up, in and out, and linking children to the account.
class AccountRepository {
  AccountRepository({
    required this.api,
    required this.session,
    required this.push,
  });

  final ApiConsumer api;
  final GuardianSession session;
  final PushRegistration push;

  Future<Either<Failure, Unit>> register({
    required String code,
    required String name,
    required String phone,
    required String password,
    required Relationship relationship,
  }) => _start(EndPoint.register, {
    'code': code,
    'name': name,
    'phone': phone,
    'password': password,
    'relationship': relationship.name,
  });

  Future<Either<Failure, Unit>> login({
    required String phone,
    required String password,
  }) => _start(EndPoint.login, {'phone': phone, 'password': password});

  /// Every child of the account, the new one among them.
  Future<Either<Failure, List<Child>>> link({
    required String code,
    required Relationship relationship,
  }) => _try(() async {
    final response = await api.post(
      EndPoint.link,
      data: {'code': code, 'relationship': relationship.name},
    );
    return Child.listFrom((response['data'] as Map)['children']);
  });

  /// Whether the account works again.
  Future<Either<Failure, Unit>> check() => _try(() async {
    final response = await api.get(EndPoint.me);
    await session.refresh(_guardianIn(response));
    return unit;
  });

  /// Without a connection too: what counts is that this phone forgets.
  Future<void> logout() async {
    await push.remove();
    await _try(() => api.post(EndPoint.logout));
    await session.end();
  }

  /// For good. The server forgets this phone together with the account.
  Future<Either<Failure, Unit>> delete({required String password}) =>
      _try(() async {
        await api.post(EndPoint.deleteAccount, data: {'password': password});
        await session.end();
        return unit;
      });

  Future<Either<Failure, Unit>> _start(
    String path,
    Map<String, dynamic> data,
  ) => _try(() async {
    final response = await api.post(path, data: data);
    await session.start(
      token: (response['data'] as Map)['token'] as String,
      guardian: _guardianIn(response),
    );
    return unit;
  });

  static Guardian _guardianIn(dynamic response) => Guardian.fromJson(
    (response['data'] as Map)['guardian'] as Map<String, dynamic>,
  );

  Future<Either<Failure, T>> _try<T>(Future<T> Function() request) async {
    try {
      return Right(await request());
    } catch (e, stackTrace) {
      return Left(Failure.from(e, stackTrace));
    }
  }
}
