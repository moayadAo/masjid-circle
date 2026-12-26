import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_parents/feature/children/data/child.dart';

class ChildCard extends StatelessWidget {
  const ChildCard({super.key, required this.child, required this.onTap});

  final Child child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyle.bodyMd(
      context,
    ).copyWith(color: context.colors.mutedForeground);
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  child.name,
                  style: AppTextStyle.headlineMd(context),
                ),
              ),
              if (child.status != 'active')
                StudentStatusBadge(status: child.status),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: AppIconSize.xs,
                color: context.colors.mutedForeground,
              ),
            ],
          ),
          Text(
            [
              child.circle ?? 'ليس في حلقة في الدورة الحالية',
              ?child.teacher,
            ].join('، '),
            style: muted,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            children: [
              _Figure(
                icon: Icons.star_outline_rounded,
                label: 'مجموع النقاط',
                value: '${child.points}',
              ),
              _Figure(
                icon: Icons.event_available_outlined,
                label: 'الحضور في آخر 30 يومًا',
                // The server says 0 for "no lessons" too.
                value: child.attendanceRate == 0
                    ? 'لا حضور مسجّل'
                    : '${plainNumber(child.attendanceRate)}%',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: AppIconSize.md, color: context.colors.primary),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppTextStyle.labelLg(context, null, 16)),
            Text(
              label,
              style: AppTextStyle.bodyMd(
                context,
              ).copyWith(color: context.colors.mutedForeground, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}
