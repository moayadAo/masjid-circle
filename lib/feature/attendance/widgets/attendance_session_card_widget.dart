import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/sync_mark_chip.dart';
import 'package:masjid/feature/attendance/data/attendance_models.dart';

class AttendanceSessionCardWidget extends StatelessWidget {
  final AttendanceSessionModel session;
  final VoidCallback onTap;

  const AttendanceSessionCardWidget({
    super.key,
    required this.session,
    required this.onTap,
  });

  Color _accentColor(BuildContext context) {
    return switch (session.status) {
      'submitted' => context.colors.primary,
      'draft' => context.colors.accentStrong,
      'locked' => context.colors.mutedForeground,
      _ => context.colors.mutedForeground,
    };
  }

  (String, Color, Color) _badgeConfig(BuildContext context) {
    return switch (session.status) {
      'submitted' => (
        'تم التسليم',
        context.colors.primarySurface,
        context.colors.primary,
      ),
      'draft' => (
        session.isDraft ? 'لم تُحفظ بعد' : 'مسودة',
        context.colors.accentSurface,
        context.colors.accentStrong,
      ),
      'locked' => (
        'مقفلة',
        context.colors.muted,
        context.colors.mutedForeground,
      ),
      _ => (
        session.status,
        context.colors.muted,
        context.colors.mutedForeground,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeText) = _badgeConfig(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border(
            right: BorderSide(color: _accentColor(context), width: 4),
          ),
          boxShadow: [
            BoxShadow(
              color: context.colors.primary.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  session.date,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(color: context.colors.primary, fontSize: 16),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(
                      AppRadius.md,
                    ), //! here was full
                  ),
                  child: Text(
                    badgeLabel,
                    style: AppTextStyle.labelLg(context, badgeText, null),
                  ),
                ),
              ],
            ),

            if (session.openedBy != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _MetaItem(icon: Icons.person_outline, text: session.openedBy!),
            ],
            SyncMarkChip(mark: session.sync),

            // ── Notes ─────────────────────────────────────────
            if (session.notes != null && session.notes!.isNotEmpty) ...[
              const Divider(height: AppSpacing.md),
              Row(
                children: [
                  Icon(
                    Icons.notes_outlined,
                    size: AppIconSize.sm,
                    color: context.colors.mutedForeground,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      session.notes!,
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.mutedForeground,
                        null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: AppIconSize.sm, color: context.colors.mutedForeground),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            text,
            style: AppTextStyle.bodyMd(
              context,
            ).copyWith(color: context.colors.mutedForeground),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
