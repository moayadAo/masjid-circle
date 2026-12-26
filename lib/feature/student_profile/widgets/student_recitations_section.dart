import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/widgets/offline_notice.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_recitations_tab.dart';
import 'package:masjid/feature/circles/widgets/circle_recitation/recitation_card.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/feature/recitation/widgets/recitation_actions.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/filter_button.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_core/widgets/states/empty_view.dart';
import 'package:masjid_core/widgets/states/error_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';
import 'package:shimmer/shimmer.dart';

/// The student's recitations, as a part of the profile's scroll.
class StudentRecitationsSection extends StatelessWidget {
  const StudentRecitationsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<RecitationsCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.colors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.history_edu_rounded,
                  size: AppIconSize.sm,
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'سجل التسميع',
                  style: AppTextStyle.headlineMd(
                    context,
                  ).copyWith(fontSize: 18),
                ),
              ),
              FilterButton(
                isActive: cubit.isFiltered,
                onTap: () => showRecitationsFilter(context, cubit),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ..._content(context, cubit),
      ],
    );
  }

  List<Widget> _content(BuildContext context, RecitationsCubit cubit) {
    final state = cubit.state;
    final items = state.items;
    final failure = state.failure;
    if (items == null) {
      return [
        if (failure == null)
          const _RecitationsShimmer()
        else
          ErrorView(failure: failure, onRetry: cubit.load),
      ];
    }
    return [
      if (failure != null && failure.isUnreachable) ...[
        const OfflineNotice(),
        const SizedBox(height: AppSpacing.md),
      ] else if (failure != null) ...[
        NoticeStrip(icon: Icons.info_outline, text: failure.message),
        const SizedBox(height: AppSpacing.md),
      ],
      if (items.isEmpty)
        EmptyView(
          icon: Icons.menu_book_outlined,
          title: recitationsEmptyText(filtered: cubit.isFiltered),
        ),
      for (final recitation in items) ...[
        RecitationCard(
          recitation: recitation,
          showStudent: false,
          actions: RecitationActions(recitation: recitation, cubit: cubit),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      if (state.loadingMore) const LoadingIndicator(),
    ];
  }
}

class _RecitationsShimmer extends StatelessWidget {
  const _RecitationsShimmer();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: context.colors.muted,
      highlightColor: context.colors.card,
      child: Column(
        children: List.generate(
          3,
          (_) => Container(
            height: 110,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: context.colors.muted,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
          ),
        ),
      ),
    );
  }
}
