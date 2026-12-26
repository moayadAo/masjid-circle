import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/feature/points/data/model/rewards.dart';

/// What the teacher may still give away in this circle.
class RewardBudgetCard extends StatelessWidget {
  const RewardBudgetCard({
    super.key,
    required this.budget,
    required this.onOpenGrants,
  });

  final RewardBudget budget;
  final VoidCallback onOpenGrants;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onOpenGrants,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.card_giftcard_rounded,
                    color: context.colors.primary,
                    size: AppIconSize.sm,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'رصيد المكافآت حتى ${budget.periodEnd}',
                      style: AppTextStyle.labelLg(context, null, 15),
                    ),
                  ),
                  Text(
                    'السجل',
                    style: AppTextStyle.labelLg(
                      context,
                      context.colors.primary,
                      13,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward,
                    color: context.colors.primary,
                    size: AppIconSize.xs,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _Figure(label: 'المخصص', value: budget.total),
                  _Figure(label: 'المصروف', value: budget.spent),
                  _Figure(
                    label: 'المتبقي',
                    value: budget.remaining,
                    color: context.colors.primary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: budget.total == 0
                        ? 0
                        : (budget.spent / budget.total).clamp(0, 1),
                    minHeight: 6,
                    color: context.colors.primary,
                    backgroundColor: context.colors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: AppTextStyle.headlineMd(
            context,
          ).copyWith(color: color, fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          style: AppTextStyle.bodyMd(
            context,
          ).copyWith(color: context.colors.mutedForeground, fontSize: 13),
        ),
      ],
    ),
  );
}
