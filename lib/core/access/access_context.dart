import 'dart:convert';

import 'package:flutter/foundation.dart';

/// What the signed-in user may do, exactly as the server said.
///
/// Anything the server did not mention is not allowed.
@immutable
class AccessContext {
  const AccessContext({
    this.roles = const [],
    this.permissions = const [],
    this.abilities = const {},
    this.features = const {},
    this.circlesCount = 0,
    this.cycleId,
    this.cycleName,
  });

  static const none = AccessContext();

  final List<String> roles;
  final List<String> permissions;
  final Map<String, bool> abilities;
  final Map<String, bool> features;
  final int circlesCount;

  /// The active cycle, or null when the mosque has none right now.
  final int? cycleId;
  final String? cycleName;

  bool can(String ability) => abilities[ability] ?? false;

  bool hasFeature(String feature) => features[feature] ?? false;

  bool hasPermission(String permission) => permissions.contains(permission);

  bool get hasActiveCycle => cycleId != null;

  /// Reads the `data` of `/auth/login` and `/auth/me`.
  factory AccessContext.fromAuthData(Map<String, dynamic> data) {
    final cycle = data['active_cycle'];
    final profile = data['profile'];
    final count = profile is Map ? profile['circles_count'] : null;
    return AccessContext(
      roles: _strings(data['roles']),
      permissions: _strings(data['permissions']),
      abilities: _flags(data['abilities']),
      features: _flags(data['features']),
      circlesCount: count is num ? count.toInt() : 0,
      cycleId: cycle is Map ? (cycle['id'] as num?)?.toInt() : null,
      cycleName: cycle is Map ? cycle['name'] as String? : null,
    );
  }

  String encode() => jsonEncode({
    'roles': roles,
    'permissions': permissions,
    'abilities': abilities,
    'features': features,
    'profile': {'circles_count': circlesCount},
    'active_cycle': cycleId == null ? null : {'id': cycleId, 'name': cycleName},
  });

  /// An unreadable value means no access until the server is asked again.
  factory AccessContext.decode(String? encoded) {
    if (encoded == null) return none;
    try {
      return AccessContext.fromAuthData(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
    } catch (_) {
      return none;
    }
  }

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  // PHP sends an empty map as `[]`.
  static Map<String, bool> _flags(Object? value) => value is Map
      ? {for (final e in value.entries) '${e.key}': e.value == true}
      : const {};

  @override
  bool operator ==(Object other) =>
      other is AccessContext &&
      listEquals(other.roles, roles) &&
      listEquals(other.permissions, permissions) &&
      mapEquals(other.abilities, abilities) &&
      mapEquals(other.features, features) &&
      other.circlesCount == circlesCount &&
      other.cycleId == cycleId &&
      other.cycleName == cycleName;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(roles),
    Object.hashAll(permissions),
    circlesCount,
    cycleId,
    cycleName,
  );
}
