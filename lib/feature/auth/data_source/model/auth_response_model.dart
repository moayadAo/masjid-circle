import 'package:masjid/core/access/access_context.dart';

/// Answer of `POST /auth/login`.
class AuthResponseModel {
  final String token;
  final UserModel user;
  final AccessContext access;

  const AuthResponseModel({
    required this.token,
    required this.user,
    required this.access,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return AuthResponseModel(
      token: data['token'] as String,
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      access: AccessContext.fromAuthData(data),
    );
  }
}

/// Answer of `GET /auth/me`: the same without a token.
class MeResponseModel {
  final UserModel user;
  final AccessContext access;

  const MeResponseModel({required this.user, required this.access});

  factory MeResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return MeResponseModel(
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      access: AccessContext.fromAuthData(data),
    );
  }
}

class UserModel {
  final int id;
  final String name;

  const UserModel({required this.id, required this.name});

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
    );
  }
}
