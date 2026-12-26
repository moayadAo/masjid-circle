import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/shared/models/recitation_model.dart';
import 'package:masjid/shared/models/record_labels.dart';
import 'package:masjid/shared/quran/page_range.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/ui/labels.dart';

/// What the student recited last, and where that leaves them. It only helps:
/// when it cannot be loaded, the form is there without it.
class RecentRecitations extends StatelessWidget {
  const RecentRecitations({
    super.key,
    required this.studentId,
    required this.onContinue,
  });

  static const _shown = 2;

  final int studentId;
  final ValueChanged<PageRange> onContinue;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        RecitationsCubit.student(repository: getIt(), studentId: studentId)
          ..load(),
    child: BlocBuilder<RecitationsCubit, ListState<RecitationModel>>(
      builder: (context, state) {
        final items = state.items ?? const [];
        if (items.isEmpty) return const SizedBox.shrink();
        final next = nextPages(items.first);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'آخر ما سمّعه',
                style: AppTextStyle.labelLg(context, null, 14),
              ),
              for (final item in items.take(_shown))
                Text(
                  [
                    ?item.rangeLabel,
                    ratingLabel(item.rating),
                    ltr(item.recitedAt),
                  ].join('، '),
                  style: AppTextStyle.bodyMd(context).copyWith(
                    color: context.colors.mutedForeground,
                    fontSize: 14,
                  ),
                ),
              if (next != null)
                TextButton.icon(
                  onPressed: () => onContinue(next),
                  icon: const Icon(Icons.redo_rounded, size: AppIconSize.sm),
                  label: Text(
                    items.first.rating == 'failed'
                        ? 'إعادة ${next.label}'
                        : 'متابعة من ${next.label}',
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
