import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/attendance/data/attendance_repository.dart';
import 'package:masjid/feature/attendance/presentation/cubit/new_session_cubit.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/error_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// Where a reminder leads: straight to the marks of that day, whether someone
/// began them already or not.
class TakeAttendancePage extends StatelessWidget {
  const TakeAttendancePage({super.key, required this.circleId, this.date});

  final int circleId;

  /// `yyyy-MM-dd`, or null for today.
  final String? date;

  void _start(NewSessionCubit cubit) => cubit.start(
    circleId: circleId,
    date: date ?? isoDate(cubit.repository.engine.now().toLocal()),
  );

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) {
      final cubit = NewSessionCubit(repository: getIt());
      _start(cubit);
      return cubit;
    },
    child: BlocConsumer<NewSessionCubit, NewSessionState>(
      listener: (context, state) {
        switch (state.result) {
          case SessionStarted(:final session) || SessionExists(:final session):
            context.pushReplacement(
              Routes.attendanceSessionPath(session.localId),
            );
          case SessionNotStarted() || null:
        }
      },
      builder: (context, state) => Scaffold(
        appBar: const PageAppBar(title: 'تسجيل الحضور'),
        body: switch (state.result) {
          SessionNotStarted(:final failure) => SingleChildScrollView(
            child: ErrorView(
              failure: failure,
              onRetry: () => _start(context.read()),
            ),
          ),
          _ => const Center(child: LoadingIndicator()),
        },
      ),
    ),
  );
}
