import 'package:masjid/core/widgets/sync_mark_chip.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/ui/recited_mark.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/ui/rating_badge.dart';

/// One recitation, as a row of a group.
class RecitationCard extends StatelessWidget {
  const RecitationCard({
    super.key,
    required this.recitation,
    this.showStudent = true,
    this.actions,
  });

  final RecitationModel recitation;

  /// Off where the whole list is about one student.
  final bool showStudent;

  /// What can be done with it, at the end of the row.
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final range = recitation.rangeLabel ?? 'تسميع';
    final caption = AppTextStyle.caption(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        12,
        AppSpacing.xs,
        12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RecitedMark(recitation: recitation),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showStudent
                      ? recitation.studentName ?? 'طالب لم يعد في الحلقة'
                      : range,
                  style: AppTextStyle.row(context),
                ),
                if (showStudent) Text(range, style: caption),
                Text(shownDay(recitation.recitedAt), style: caption),
                if (recitation.teacherName case final teacher?)
                  Text('المعلم: $teacher', style: caption),
                if (recitation.notes?.trim() case final notes?
                    when notes.isNotEmpty)
                  Text('«$notes»', style: caption),
                SyncMarkChip(mark: recitation.sync),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          RatingBadge(rating: recitation.rating),
          if (actions case final actions?)
            actions
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
