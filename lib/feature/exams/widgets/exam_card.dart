import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/ui/rating_badge.dart';

/// One exam, as a row of a group.
class ExamCard extends StatelessWidget {
  const ExamCard({
    super.key,
    required this.exam,
    this.showStudent = true,
    this.actions,
  });

  final Exam exam;

  /// Off where the whole list is about one student.
  final bool showStudent;

  /// What can be done with it, beside the rating.
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final small = AppTextStyle.caption(context);
    final student = showStudent ? exam.studentName : null;
    final score = scoreLabel(exam.score, exam.maxScore);
    final examiner = exam.examinerName ?? exam.recordedBy;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (student != null)
                      Text(student, style: AppTextStyle.row(context)),
                    Text(
                      'اختبار ${exam.rangeLabel}',
                      style: student == null
                          ? AppTextStyle.row(context)
                          : small,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              RatingBadge(rating: exam.rating),
              ?actions,
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (exam.isAwqaf) const _AwqafTag(),
              if (score != null)
                Text(
                  'الدرجة $score',
                  style: small.copyWith(
                    color: context.colors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (exam.level case final level?) Text(level, style: small),
              Text(shownDay(exam.date), style: small),
              if (examiner != null) Text('المختبِر: $examiner', style: small),
              if (exam.circleName case final circle?)
                Text(circle, style: small),
              if (exam.points > 0)
                Text(
                  '+${pointsCount(exam.points)}',
                  style: small.copyWith(
                    color: context.colors.successStrong,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (exam.notes?.trim() case final notes? when notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(notes, style: small),
          ],
        ],
      ),
    );
  }
}

class _AwqafTag extends StatelessWidget {
  const _AwqafTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
    decoration: BoxDecoration(
      color: context.colors.primarySurface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
    ),
    child: Text(
      'أوقاف',
      style: AppTextStyle.labelLg(context, context.colors.primaryStrong, 12),
    ),
  );
}
