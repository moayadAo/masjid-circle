import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/shared/format/shown_day.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/quran/page_range.dart';
import 'package:masjid/shared/ui/recited_mark.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/ui/labels.dart';
import 'package:masjid_core/widgets/app_group.dart';

/// What the student recited last, and where that leaves them. It only helps:
/// when it cannot be loaded, the form is there without it.
class RecentRecitations extends StatelessWidget {
  const RecentRecitations({
    super.key,
    required this.studentId,
    required this.chosen,
    required this.onFound,
    required this.onContinue,
  });

  final int studentId;

  /// The pages in the form, or null when it is not about pages.
  final PageRange? chosen;

  /// Where to go on, as soon as it is known.
  final ValueChanged<PageRange> onFound;

  /// The teacher asked to go on there.
  final ValueChanged<PageRange> onContinue;

  static PageRange? _next(ListState<RecitationModel> state) =>
      switch (state.items?.firstOrNull) {
        final last? => nextPages(last),
        null => null,
      };

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        RecitationsCubit.student(repository: getIt(), studentId: studentId)
          ..load(),
    child: BlocConsumer<RecitationsCubit, ListState<RecitationModel>>(
      listenWhen: (before, now) => before.items == null && now.items != null,
      listener: (_, state) {
        if (_next(state) case final next?) onFound(next);
      },
      builder: (context, state) {
        final last = state.items?.firstOrNull;
        if (last == null) return const SizedBox.shrink();
        final next = _next(state);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: AppGroup(
            children: [
              AppRow(
                leading: RecitedMark(recitation: last),
                title: 'آخر تسميع: ${last.rangeLabel ?? 'غير محدد'}',
                lines: [
                  '${ratingLabel(last.rating)}، ${shownDay(last.recitedAt)}',
                ],
              ),
              if (next != null && next != chosen)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: TextButton.icon(
                    onPressed: () => onContinue(next),
                    icon: const Icon(Icons.redo_rounded),
                    label: Text(
                      last.rating == 'failed'
                          ? 'إعادة ${next.label}'
                          : 'متابعة من ${next.label}',
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// Where a student goes on after [last]: the same pages when they did not
/// pass, otherwise the first page or half that is still missing. Null when
/// [last] was not in pages, or ended the mushaf.
PageRange? nextPages(RecitationModel last) {
  final pages = last.pages;
  if (pages == null || last.rating == 'failed') return pages;
  if (pages.toHalf == PageHalf.first) {
    return PageRange(pages.to, pages.to, fromHalf: PageHalf.second);
  }
  final page = pages.to + 1;
  return page > PageRange.lastPage ? null : PageRange(page, page);
}
