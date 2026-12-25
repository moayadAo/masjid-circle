import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/feature/circles/data/circles_repository.dart';

class CircleCardWidget extends StatelessWidget {
  final CircleSummary circle;
  final VoidCallback onTap;

  const CircleCardWidget({
    super.key,
    required this.circle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.surfaceContainerLowest,
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(AppRadius.xl),
          left: Radius.zero,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppColor.surfaceVariant),
      ),
      child: Stack(
        children: [
          // Left accent bar
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            child: Container(
              width: 4,
              decoration: const BoxDecoration(
                color: AppColor.primaryContainer,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.xl),
                  bottomLeft: Radius.circular(AppRadius.xl),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  circle.name,
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(color: AppColor.onSurface),
                ),

                const SizedBox(height: AppSpacing.md),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatCell(
                      icon: Icons.group_outlined,
                      label: 'الطلاب',
                      value: circle.studentsCount == 0
                          ? 'لا يوجد'
                          : arabicCount(
                              circle.studentsCount,
                              one: 'طالب واحد',
                              two: 'طالبان',
                              few: 'طلاب',
                              many: 'طالبًا',
                            ),
                    ),
                    if (circle.lessons.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.sm),
                      _StatCell(
                        icon: Icons.schedule_outlined,
                        label: 'المواعيد',
                        value: circle.lessons.map((l) => l.label).join('\n'),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: AppSpacing.md),

                // ── Enter button ────────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primaryContainer,
                      foregroundColor: AppColor.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward, size: AppIconSize.sm),
                    label: Text(
                      'دخول للحلقة',
                      style: AppTextStyle.labelLg(
                        context,
                        AppColor.onPrimary,
                        null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColor.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: AppIconSize.xs, color: AppColor.outline),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: AppTextStyle.bodyMd(
                    context,
                  ).copyWith(color: AppColor.outline, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyle.headlineMd(
                context,
              ).copyWith(color: AppColor.primary),
            ),
          ],
        ),
      ),
    );
  }
}
