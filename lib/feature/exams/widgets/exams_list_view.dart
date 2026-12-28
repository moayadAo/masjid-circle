import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/exam_actions.dart';
import 'package:masjid/feature/exams/widgets/exam_card.dart';
import 'package:masjid/feature/exams/widgets/exams_filter_sheet.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/filter_button.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// Exams with their filter, for the [ExamsCubit] above it.
class ExamsListView extends StatelessWidget {
  const ExamsListView({
    super.key,
    this.header,
    this.students = const [],
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget? header;

  /// To pick one from in the filter.
  final List<ExamStudent> students;
  final EdgeInsets padding;

  Future<void> _filter(BuildContext context, ExamsCubit cubit) async {
    final chosen = await showExamsFilter(
      context,
      cubit.filter,
      students: students,
    );
    if (chosen != null && !cubit.isClosed) await cubit.filterBy(chosen);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ExamsCubit, ListState<Exam>>(
      builder: (context, state) {
        final cubit = context.read<ExamsCubit>();
        final filter = cubit.filter;
        // Only the examiner's own lists offer changes.
        final mayChange =
            cubit.scope is MosqueExams || cubit.scope is MosqueStudentExams;
        return ListStateView(
          state: state,
          onRefresh: cubit.refresh,
          onLoadMore: cubit.loadMore,
          loading: const LoadingIndicator(),
          emptyText: filter.isNarrowed || filter.type != null
              ? 'لا توجد اختبارات بهذه التصفية'
              : 'لا توجد اختبارات',
          padding: padding,
          spacing: AppSpacing.sm,
          grouped: true,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?header,
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SegmentedButton<ExamType?>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: null, label: Text('الكل')),
                      ButtonSegment(value: ExamType.juz, label: Text('أجزاء')),
                      ButtonSegment(
                        value: ExamType.awqaf,
                        label: Text('أوقاف'),
                      ),
                    ],
                    selected: {filter.type},
                    onSelectionChanged: (type) =>
                        cubit.filterBy(filter.withType(type.single)),
                  ),
                  FilterButton(
                    isActive: filter.isNarrowed,
                    onTap: () => _filter(context, cubit),
                  ),
                ],
              ),
            ],
          ),
          itemBuilder: (_, exam) => ExamCard(
            exam: exam,
            showStudent:
                cubit.scope is CircleExams || cubit.scope is MosqueExams,
            actions: mayChange ? ExamActions(exam: exam, cubit: cubit) : null,
          ),
        );
      },
    );
  }
}
