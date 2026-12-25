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
    this.pointsYearId,
    this.pointsYearName,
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

  /// The points year the active cycle belongs to. Null when it has none, and
  /// then a balance is the cycle's alone.
  final int? pointsYearId;
  final String? pointsYearName;

  bool can(String ability) => abilities[ability] ?? false;

  bool hasFeature(String feature) => features[feature] ?? false;

  bool hasPermission(String permission) => permissions.contains(permission);

  bool get hasActiveCycle => cycleId != null;

  /// Reads the `data` of `/auth/login` and `/auth/me`.
  factory AccessContext.fromAuthData(Map<String, dynamic> data) {
    final cycle = data['active_cycle'];
    final profile = data['profile'];
    final count = profile is Map ? profile['circles_count'] : null;
    final yearId = cycle is Map
        ? (cycle['points_year_id'] as num?)?.toInt()
        : null;
    // The open year may be another one than the cycle's.
    final openYear = data['active_points_year'];
    final openYearIsCycles = openYear is Map && openYear['id'] == yearId;
    return AccessContext(
      roles: _strings(data['roles']),
      permissions: _strings(data['permissions']),
      abilities: _flags(data['abilities']),
      features: _flags(data['features']),
      circlesCount: count is num ? count.toInt() : 0,
      cycleId: cycle is Map ? (cycle['id'] as num?)?.toInt() : null,
      cycleName: cycle is Map ? cycle['name'] as String? : null,
      pointsYearId: yearId,
      pointsYearName: openYearIsCycles ? openYear['name'] as String? : null,
    );
  }

  String encode() => jsonEncode({
    'roles': roles,
    'permissions': permissions,
    'abilities': abilities,
    'features': features,
    'profile': {'circles_count': circlesCount},
    'active_cycle': cycleId == null
        ? null
        : {'id': cycleId, 'name': cycleName, 'points_year_id': pointsYearId},
    'active_points_year': pointsYearName == null
        ? null
        : {'id': pointsYearId, 'name': pointsYearName},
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
      other.cycleName == cycleName &&
      other.pointsYearId == pointsYearId &&
      other.pointsYearName == pointsYearName;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(roles),
    Object.hashAll(permissions),
    circlesCount,
    cycleId,
    cycleName,
    pointsYearId,
    pointsYearName,
  );
}
