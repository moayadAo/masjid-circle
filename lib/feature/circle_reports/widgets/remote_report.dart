import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/core/widgets/states/error_view.dart';
import 'package:masjid/core/widgets/states/loading_indicator.dart';
import 'package:masjid/core/widgets/states/offline_notice.dart';

/// A report that is loading, refused or there, for the [RemoteCubit] above it.
class RemoteReport<T> extends StatelessWidget {
  const RemoteReport({super.key, required this.builder, this.header});

  /// Stays in every state.
  final Widget? header;
  final List<Widget> Function(BuildContext context, T report) builder;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<RemoteCubit<T>>();
    final data = cubit.state.data;
    final failure = cubit.state.failure;
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ?header,
          if (data == null)
            failure == null
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: LoadingIndicator(),
                  )
                : ErrorView(failure: failure, onRetry: cubit.load)
          else ...[
            if (failure != null) ...[
              NoticeStrip(
                icon: Icons.info_outline,
                text: 'لم تُحدَّث الأرقام. ${failure.message}',
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            ...builder(context, data),
          ],
        ],
      ),
    );
  }
}
