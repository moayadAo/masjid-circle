import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/shared/ui/student_status_badge.dart';

enum LookupChoice { scanAnother, retry }

/// Why the scanned student cannot be opened, and what to do next.
Future<LookupChoice?> showLookupFailure(BuildContext context, Failure failure) {
  final status = switch (failure.errorCode) {
    'student_inactive' => 'inactive',
    'student_archived' => 'archived',
    _ => null,
  };
  return _show(
    context,
    title: 'لا يمكن المتابعة',
    badge: status == null ? null : StudentStatusBadge(status: status),
    message: failure.message,
    choice: failure.isUnreachable || failure is ServerFailure
        ? LookupChoice.retry
        : LookupChoice.scanAnother,
  );
}

/// The student exists, but reciting is for the teachers of their circle.
Future<LookupChoice?> showOtherCircle(
  BuildContext context, {
  required String studentName,
  required String? circleName,
}) => _show(
  context,
  title: studentName,
  message: circleName == null
      ? 'هذا الطالب ليس من طلاب حلقاتك، وتسجيل تسميعه لمعلم حلقته.'
      : 'هذا الطالب في «$circleName»، وتسجيل تسميعه لمعلم حلقته.',
  choice: LookupChoice.scanAnother,
);

Future<LookupChoice?> _show(
  BuildContext context, {
  required String title,
  required String message,
  required LookupChoice choice,
  Widget? badge,
}) => showDialog<LookupChoice>(
  context: context,
  builder: (context) => Directionality(
    textDirection: TextDirection.rtl,
    child: AlertDialog(
      title: Text(title, style: AppTextStyle.headlineMd(context)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null) ...[badge, const SizedBox(height: AppSpacing.sm)],
          Text(message, style: AppTextStyle.bodyMd(context)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إغلاق'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, choice),
          child: Text(switch (choice) {
            LookupChoice.scanAnother => 'مسح بطاقة أخرى',
            LookupChoice.retry => 'إعادة المحاولة',
          }),
        ),
      ],
    ),
  ),
);
