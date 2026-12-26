import 'package:flutter/foundation.dart';
import 'package:masjid_core/format/json_num.dart';

/// The person using this app.
@immutable
class Guardian {
  const Guardian({
    required this.id,
    required this.name,
    required this.phone,
    this.mosque,
  });

  factory Guardian.fromJson(Map<String, dynamic> json) => Guardian(
    id: asInt(json['id']),
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    mosque: (json['mosque'] as Map?)?['name'] as String?,
  );

  final int id;
  final String name;
  final String phone;
  final String? mosque;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    if (mosque != null) 'mosque': {'name': mosque},
  };
}

/// What the guardian is to the child.
enum Relationship {
  father('الأب'),
  mother('الأم'),
  other('غير ذلك');

  const Relationship(this.label);
  final String label;
}
