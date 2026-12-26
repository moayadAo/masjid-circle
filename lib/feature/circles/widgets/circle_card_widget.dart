import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/widgets/app_button.dart';
import 'package:masjid/core/widgets/app_card.dart';
import 'package:masjid/core/widgets/status_chip.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';

/// A circle, what is left to do in it today, and the short way to do it.
class CircleCardWidget extends StatelessWidget {
  const CircleCardWidget({
    super.key,
    required this.circle,
    required this.today,
    required this.onTap,
    this.attendance,
    this.opening = false,
    this.onAttendance,
    this.onRecite,
  });

  final CircleSummary circle;
  final DateTime today;
  final VoidCallback onTap;

  /// Today's, once somebody began it.
  final DayAttendance? attendance;
  final bool opening;

  /// Null when the user takes no attendance here.
  final VoidCallback? onAttendance;

  /// Null when the user records no recitations.
  final VoidCallback? onRecite;

  /// Without a lesson today there is no attendance to take, but one that was
  /// begun can always be opened. A circle without a timetable meets any day.
  bool get _offersAttendance =>
      onAttendance != null &&
      (attendance != null ||
          circle.lessons.isEmpty ||
          circle.lessonOn(today) != null);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  circle.name,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(fontSize: 20, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: context.colors.mutedForeground,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              circle.studentsCount == 0
                  ? 'لا يوجد طلاب'
                  : arabicCount(
                      circle.studentsCount,
                      one: 'طالب واحد',
                      two: 'طالبان',
                      few: 'طلاب',
                      many: 'طالبًا',
                    ),
              for (final lesson in circle.lessons) lesson.label,
            ].join('، '),
            style: AppTextStyle.bodyMd(
              context,
            ).copyWith(color: context.colors.mutedForeground, fontSize: 14),
          ),
          if (_offersAttendance) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _TodayChip(
                attendance: attendance,
                lesson: circle.lessonOn(today),
              ),
            ),
          ],
          if (_offersAttendance || onRecite != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (_offersAttendance) Expanded(child: _attendanceButton()),
                if (_offersAttendance && onRecite != null)
                  const SizedBox(width: AppSpacing.sm),
                if (onRecite != null)
                  Expanded(
                    child: AppButton.secondary(
                      label: 'تسميع',
                      icon: Icons.menu_book_outlined,
                      onPressed: onRecite,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _attendanceButton() => switch (attendance) {
    null => AppButton(
      label: 'أخذ الحضور',
      icon: Icons.fact_check_outlined,
      loading: opening,
      onPressed: onAttendance,
    ),
    DayAttendance(isDraft: true) => AppButton(
      label: 'متابعة الحضور',
      icon: Icons.fact_check_outlined,
      loading: opening,
      onPressed: onAttendance,
    ),
    _ => AppButton.secondary(
      label: 'الحضور',
      icon: Icons.fact_check_outlined,
      loading: opening,
      onPressed: onAttendance,
    ),
  };
}

class _TodayChip extends StatelessWidget {
  const _TodayChip({required this.attendance, required this.lesson});

  final DayAttendance? attendance;
  final Lesson? lesson;

  @override
  Widget build(BuildContext context) => switch (attendance) {
    null => StatusChip(
      icon: Icons.schedule_rounded,
      label: lesson == null
          ? 'لم يؤخذ حضور اليوم'
          : 'درس اليوم ${lesson!.time}، لم يؤخذ الحضور',
      background: context.colors.warningSurface,
      foreground: context.colors.warningStrong,
    ),
    DayAttendance(isDraft: true) => StatusChip(
      icon: Icons.edit_outlined,
      label: 'حضور اليوم لم يُحفظ بعد',
      background: context.colors.warningSurface,
      foreground: context.colors.warningStrong,
    ),
    DayAttendance(:final attended, :final total) => StatusChip(
      icon: Icons.check_circle_rounded,
      label: 'أُخذ حضور اليوم: $attended من $total',
      background: context.colors.successSurface,
      foreground: context.colors.successStrong,
    ),
  };
}
