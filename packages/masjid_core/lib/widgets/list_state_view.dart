import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/core_scope.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_core/widgets/states/empty_view.dart';
import 'package:masjid_core/widgets/states/error_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// Every list in the app: loading, error with a retry, empty, or the items,
/// with a note above them when they may be out of date.
class ListStateView<T> extends StatelessWidget {
  const ListStateView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.itemBuilder,
    required this.loading,
    required this.emptyText,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyAction,
    this.onLoadMore,
    this.header,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.spacing = AppSpacing.md,
    this.grouped = false,
  });

  final ListState<T> state;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget loading;
  final String emptyText;
  final IconData emptyIcon;

  /// The way out of an empty list, like adding the first item.
  final Widget? emptyAction;
  final VoidCallback? onLoadMore;

  /// Stays above the list in every state.
  final Widget? header;
  final EdgeInsets padding;
  final double spacing;

  /// The items are rows of one surface, with a line between them, instead of a
  /// card each.
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final items = state.items;
    final failure = state.failure;
    if (items == null && failure == null) {
      return header == null
          ? loading
          : Column(
              children: [
                Padding(padding: padding, child: header),
                Expanded(child: loading),
              ],
            );
    }

    final top = [
      ?header,
      if (items != null && failure != null) _Note(failure: failure),
      if (items == null) ErrorView(failure: failure!, onRetry: onRefresh),
      if (items != null && items.isEmpty)
        EmptyView(icon: emptyIcon, title: emptyText, action: emptyAction),
    ];
    final count = items?.length ?? 0;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis == Axis.vertical &&
            notification.metrics.extentAfter < 200) {
          onLoadMore?.call();
        }
        return false;
      },
      child: RefreshIndicator(
        color: context.colors.primary,
        onRefresh: onRefresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: top.length + count + (state.loadingMore ? 1 : 0),
          separatorBuilder: (_, index) {
            final above = index - top.length;
            return grouped && above >= 0 && above < count - 1
                ? const GroupLine()
                : SizedBox(height: spacing);
          },
          itemBuilder: (context, index) {
            if (index < top.length) return top[index];
            final i = index - top.length;
            if (i >= count) return const LoadingIndicator();
            final item = itemBuilder(context, items![i]);
            return grouped
                ? GroupPart(first: i == 0, last: i == count - 1, child: item)
                : item;
          },
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.failure});
  final Failure failure;

  @override
  Widget build(BuildContext context) => failure.isUnreachable
      ? CoreScope.of(context).offlineNotice(context)
      : NoticeStrip(icon: Icons.info_outline, text: failure.message);
}
