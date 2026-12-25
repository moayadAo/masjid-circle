/// The saves that can wait for a connection, named as `POST /sync` names them.
enum OpType {
  attendanceOpen('attendance.open'),
  attendanceRecords('attendance.records'),
  recitationCreate('recitation.create'),
  recitationUpdate('recitation.update'),
  recitationDelete('recitation.delete'),
  juzExamCreate('juz_exam.create');

  const OpType(this.wire);
  final String wire;

  /// Whether this op brings its record into being. Without it, later ops on
  /// the same record have nothing to act on.
  bool get creates =>
      this == attendanceOpen ||
      this == recitationCreate ||
      this == juzExamCreate;
}

enum OpState {
  /// Waiting for a connection.
  pending,

  /// In a request right now.
  sending,

  /// The server has it.
  applied,

  /// The server said no. The teacher has to do something.
  rejected,

  /// Someone else changed the same record. The teacher chooses.
  conflict;

  bool get isWaiting => this == pending || this == sending;
  bool get needsAttention => this == rejected || this == conflict;
}

/// Why the server refused an op.
enum RefusalReason {
  validation('validation'),
  overlap('overlap'),
  cycleChanged('cycle_changed'),
  circleAccessDenied('circle_access_denied'),
  forbidden('forbidden'),
  studentNotInCircle('student_not_in_circle'),
  sessionLocked('session_locked'),
  notFound('not_found'),
  dependencyFailed('dependency_failed'),
  tooOld('too_old'),
  serverError('server_error'),
  unknown('unknown');

  const RefusalReason(this.wire);
  final String wire;

  static RefusalReason parse(String? wire) => values.firstWhere(
    (reason) => reason.wire == wire,
    orElse: () => RefusalReason.unknown,
  );

  /// Changing the data can make the server accept it.
  bool get canEdit => this == validation || this == overlap;

  /// Sending the very same data again can work, once the management has fixed
  /// the cause.
  bool get canRetry => switch (this) {
    circleAccessDenied ||
    forbidden ||
    studentNotInCircle ||
    sessionLocked ||
    dependencyFailed ||
    serverError ||
    unknown => true,
    validation || overlap || cycleChanged || notFound || tooOld => false,
  };
}

/// A save to be queued.
class NewOp {
  const NewOp({
    required this.type,
    required this.entityId,
    required this.payload,
    this.circleName,
    this.studentName,
    this.createdAt,
  });

  final OpType type;
  final String entityId;
  final Map<String, dynamic> payload;
  final String? circleName;
  final String? studentName;

  /// When the teacher did it, if that was before saving.
  final DateTime? createdAt;
}
