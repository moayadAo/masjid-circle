import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/core/widgets/app_error_widget.dart';
import 'package:masjid/core/widgets/loading_indicator.dart';
import 'package:masjid/core/widgets/offline_notice.dart';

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
                : AppErrorWidget(
                    message: failure.message,
                    // Asking again changes nothing about a missing right.
                    onRetry: failure is ForbiddenFailure ? null : cubit.load,
                  )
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
