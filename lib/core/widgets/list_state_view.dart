import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/lists/list_state.dart';
import 'package:masjid/core/widgets/app_error_widget.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/core/widgets/offline_notice.dart';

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
    this.onLoadMore,
    this.header,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.spacing = AppSpacing.md,
  });

  final ListState<T> state;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget loading;
  final String emptyText;
  final VoidCallback? onLoadMore;

  /// Stays above the list in every state.
  final Widget? header;
  final EdgeInsets padding;
  final double spacing;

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
      if (items == null)
        AppErrorWidget(message: failure!.message, onRetry: onRefresh),
      if (items != null && items.isEmpty) _Empty(text: emptyText),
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
        color: AppColor.primary,
        onRefresh: onRefresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: top.length + count + (state.loadingMore ? 1 : 0),
          separatorBuilder: (_, _) => SizedBox(height: spacing),
          itemBuilder: (context, index) {
            if (index < top.length) return top[index];
            final i = index - top.length;
            return i < count
                ? itemBuilder(context, items![i])
                : const LoadingIndicator();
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
      ? const OfflineNotice()
      : NoticeStrip(icon: Icons.info_outline, text: failure.message);
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppTextStyle.bodyLg(context).copyWith(color: AppColor.outline),
    ),
  );
}
