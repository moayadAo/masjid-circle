import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/json_num.dart';
import 'package:masjid_core/ui/student_status_badge.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_parents/feature/children/data/child.dart';

class ChildCard extends StatelessWidget {
  const ChildCard({super.key, required this.child, required this.onTap});

  final Child child;
  final VoidCallback onTap;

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
                child: Text(child.name, style: AppTextStyle.title(context)),
              ),
              if (child.status != 'active')
                StudentStatusBadge(status: child.status),
              const OpensMark(),
            ],
          ),
          Text(
            [
              child.circle ?? 'ليس في حلقة في الدورة الحالية',
              ?child.teacher,
            ].join('، '),
            style: AppTextStyle.caption(context),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Figure(
                  label: 'الحضور في آخر 30 يومًا',
                  // The server says 0 for "no lessons" too.
                  value: child.attendanceRate == 0
                      ? 'لا حضور مسجّل'
                      : '${plainNumber(child.attendanceRate)}%',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _Figure(label: 'مجموع النقاط', value: '${child.points}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: AppTextStyle.headlineMd(
          context,
        ).copyWith(fontWeight: FontWeight.w700),
      ),
      Text(label, style: AppTextStyle.caption(context)),
    ],
  );
}
