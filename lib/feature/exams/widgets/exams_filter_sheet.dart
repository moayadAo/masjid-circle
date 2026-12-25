import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/widgets/bottom_sheet_frame.dart';
import 'package:masjid/core/widgets/date_range_sheet.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';

/// Someone whose exams can be picked from a list.
typedef ExamStudent = ({int id, String name});

/// The chosen filter, or null when nothing was applied.
Future<ExamFilter?> showExamsFilter(
  BuildContext context,
  ExamFilter filter, {
  List<ExamStudent> students = const [],
}) => showFormSheet<ExamFilter>(
  context,
  (_) => ExamsFilterSheet(filter: filter, students: students),
);

class ExamsFilterSheet extends StatefulWidget {
  const ExamsFilterSheet({
    super.key,
    required this.filter,
    this.students = const [],
  });

  final ExamFilter filter;

  /// Empty where the list is about one student, or about the whole mosque.
  final List<ExamStudent> students;

  @override
  State<ExamsFilterSheet> createState() => _ExamsFilterSheetState();
}

class _ExamsFilterSheetState extends State<ExamsFilterSheet> {
  late ExamRating? _rating = widget.filter.rating;
  late int? _juz = widget.filter.juz;
  late int? _studentId = widget.filter.studentId;
  late String? _from = widget.filter.from;
  late String? _to = widget.filter.to;
  late ExamOrder _order = widget.filter.order;

  void _apply() => Navigator.pop(
    context,
    ExamFilter(
      type: widget.filter.type,
      rating: _rating,
      juz: _juz,
      studentId: _studentId,
      from: _from,
      to: _to,
      order: _order,
    ),
  );

  @override
  Widget build(BuildContext context) {
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Text(text, style: AppTextStyle.labelLg(context, null, 15)),
    );
    return BottomSheetFrame(
      title: 'تصفية الاختبارات',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.students.isNotEmpty) ...[
            title('الطالب'),
            DropdownButtonFormField<int?>(
              initialValue: _studentId,
              isExpanded: true,
              items: [
                const DropdownMenuItem(child: Text('كل الطلاب')),
                for (final student in widget.students)
                  DropdownMenuItem(
                    value: student.id,
                    child: Text(student.name),
                  ),
              ],
              onChanged: (id) => _studentId = id,
            ),
          ],
          title('التقييم'),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final rating in ExamRating.values)
                ChoiceChip(
                  label: Text(rating.label),
                  selected: _rating == rating,
                  onSelected: (on) =>
                      setState(() => _rating = on ? rating : null),
                ),
            ],
          ),
          // An Awqaf exam covers a range, which the server cannot search in.
          if (widget.filter.type != ExamType.awqaf) ...[
            title('الجزء'),
            DropdownButtonFormField<int?>(
              initialValue: _juz,
              isExpanded: true,
              items: [
                const DropdownMenuItem(child: Text('كل الأجزاء')),
                for (var juz = 1; juz <= 30; juz++)
                  DropdownMenuItem(value: juz, child: Text('الجزء $juz')),
              ],
              onChanged: (juz) => _juz = juz,
            ),
          ],
          title('الفترة'),
          DateRangeFields(
            from: _from,
            to: _to,
            onChanged: (from, to) => setState(() {
              _from = from;
              _to = to;
            }),
          ),
          title('الترتيب'),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final order in ExamOrder.values)
                ChoiceChip(
                  label: Text(order.label),
                  selected: _order == order,
                  onSelected: (_) => setState(() => _order = order),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: _apply, child: const Text('تطبيق')),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, ExamFilter(type: widget.filter.type)),
            child: const Text('إزالة التصفية'),
          ),
        ],
      ),
    );
  }
}
