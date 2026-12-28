import 'package:masjid/feature/student_profile/data_source/model/student_detail_model.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/student_status_badge.dart';

/// Who this is. The name is not repeated: it stands in the bar above.
class StudentProfileHeader extends StatelessWidget {
  const StudentProfileHeader({super.key, required this.student});

  final StudentDetailModel student;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    child: Row(
      children: [
        Expanded(
          child: Text(
            student.publicCode,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: AppTextStyle.caption(context),
          ),
        ),
        // Nearly everyone is active. Only the others stand out.
        if (student.status != 'active') ...[
          const SizedBox(width: AppSpacing.sm),
          StudentStatusBadge(status: student.status),
        ],
      ],
    ),
  );
}
