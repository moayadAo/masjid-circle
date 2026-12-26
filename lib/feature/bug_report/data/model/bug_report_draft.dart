import 'package:flutter/foundation.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/feature/bug_report/data/model/screenshot.dart';
import 'package:uuid/uuid.dart';

/// A report being written, or waiting for a connection.
@immutable
class BugReportDraft {
  const BugReportDraft({
    required this.key,
    required this.context,
    this.description = '',
    this.steps = '',
    this.screenshot,
    this.isWaiting = false,
  });

  factory BugReportDraft.about(ProblemContext context) =>
      BugReportDraft(key: const Uuid().v4(), context: context);

  factory BugReportDraft.fromJson(
    Map<String, dynamic> json,
    Uint8List? image,
  ) => BugReportDraft(
    key: json['key'] as String,
    context: ProblemContext.fromJson(json['context'] as Map<String, dynamic>),
    description: json['description'] as String,
    steps: json['steps'] as String,
    isWaiting: json['is_waiting'] as bool,
    screenshot: image == null ? null : Screenshot.of(image),
  );

  static const minDescription = 10;
  static const maxText = 4000;

  /// Sending the same report again under it never stores it twice.
  final String key;
  final ProblemContext context;
  final String description;
  final String steps;
  final Screenshot? screenshot;

  /// The user asked to send it once there is a connection.
  final bool isWaiting;

  bool get isEmpty =>
      description.trim().isEmpty && steps.trim().isEmpty && screenshot == null;

  String? get descriptionError => description.trim().length < minDescription
      ? 'اكتب وصفًا من $minDescription أحرف على الأقل.'
      : null;

  /// A changed report is a new one for the server, so it gets a new [key].
  BugReportDraft edited({
    String? description,
    String? steps,
    Screenshot? Function()? screenshot,
  }) => BugReportDraft(
    key: const Uuid().v4(),
    context: context,
    description: description ?? this.description,
    steps: steps ?? this.steps,
    screenshot: screenshot == null ? this.screenshot : screenshot(),
    isWaiting: isWaiting,
  );

  BugReportDraft waiting({required bool waiting}) => BugReportDraft(
    key: key,
    context: context,
    description: description,
    steps: steps,
    screenshot: screenshot,
    isWaiting: waiting,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'context': context.toJson(),
    'description': description,
    'steps': steps,
    'is_waiting': isWaiting,
  };
}
