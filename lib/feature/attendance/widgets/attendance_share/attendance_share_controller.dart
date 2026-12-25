import 'package:flutter/widgets.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/share/share_images.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/widgets/attendance_share/attendance_full_table_capture.dart';

class AttendanceShareController {
  AttendanceShareController._();

  /// Shares [session]'s whole table. False when no picture could be made.
  static Future<bool> captureAndShare({
    required BuildContext context,
    required AttendanceSessionModel session,
    bool includeStudentDetails = false,
  }) {
    final records = session.sortedRecords;
    // Two even halves read better than a full page and a short one.
    final perPage = records.length <= 15
        ? records.length + 1
        : (records.length / 2).ceil();
    return shareAsImages(
      context,
      pages: [
        for (final page in inPages(records, perPage))
          AttendanceFullTableCapture(session: session, records: page),
      ],
      fileName: 'attendance_${session.circleId}_${session.date}',
      text: [
        'سجل الحضور - ${ltr(session.date)}',
        if (includeStudentDetails) ...[
          '',
          for (final record in records)
            '${record.studentName}: ${_statusText(record.status)}',
        ],
      ].join('\n'),
    );
  }

  static String _statusText(String status) => switch (status) {
    'present' => 'حاضر ✅',
    'late' => 'متأخر 🕒',
    'absent' => 'غائب ❌',
    'excused' => 'غياب مبرر 📝',
    _ => status,
  };
}
