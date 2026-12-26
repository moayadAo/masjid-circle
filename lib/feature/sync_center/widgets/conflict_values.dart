import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/sync/sync_op.dart';
import 'package:masjid/feature/sync_center/data/sync_center_repository.dart';
import 'package:masjid/feature/sync_center/presentation/cubit/sync_center_cubit.dart';
import 'package:masjid/feature/sync_center/widgets/op_labels.dart';
import 'package:masjid/shared/models/record_labels.dart';

/// «قيمتي» beside «قيمة الخادم», for everything in dispute.
class ConflictValues extends StatelessWidget {
  const ConflictValues({super.key, required this.op});

  final OutboxOp op;

  List<({String? about, String mine, String theirs})> _rows(
    Map<int, String> names,
  ) {
    if (op.type == OpType.attendanceRecords) {
      return [
        for (final conflict in SyncCenterRepository.conflictsOf(op))
          (
            about: names[conflict['student_id']] ?? 'طالب لم يعد في الحلقة',
            mine: _mark(conflict['client']),
            theirs: _mark(conflict['server']),
          ),
      ];
    }
    final server = op.result?['server_state'] as Map<String, dynamic>?;
    return [
      (
        about: null,
        mine: op.type == OpType.recitationDelete
            ? 'حذف التسميع'
            : recitationContent(op.payload),
        theirs: server == null ? 'محذوف' : recitationContent(server),
      ),
    ];
  }

  static String _mark(Object? side) {
    final mark = side is Map ? side : const {};
    final note = mark['note'];
    final status = attendanceLabel('${mark['status'] ?? ''}');
    return note is String && note.isNotEmpty ? '$status ($note)' : status;
  }

  @override
  Widget build(BuildContext context) {
    final names = context.select<SyncCenterCubit, Map<int, String>>(
      (c) => c.state.studentNames,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in _rows(names)) ...[
          if (row.about != null)
            Text(row.about!, style: AppTextStyle.bodyMd(context)),
          _Value(label: 'قيمتي', value: row.mine),
          _Value(label: 'قيمة الخادم', value: row.theirs),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _Value extends StatelessWidget {
  const _Value({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.bodyMd(context).copyWith(fontSize: 13);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: style.copyWith(color: context.colors.mutedForeground),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: style.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
