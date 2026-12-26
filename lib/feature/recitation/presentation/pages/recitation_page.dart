import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/app_button.dart';
import 'package:masjid/core/widgets/page_app_bar.dart';
import 'package:masjid/feature/home/home_menu.dart';
import 'package:masjid/feature/home/main_teacher_nav_bar.dart';
import 'package:masjid/feature/notifications/widgets/notification_bell.dart';
import 'package:masjid/feature/recitation/data/student_lookup_repository.dart';
import 'package:masjid/feature/recitation/presentation/cubit/student_lookup_cubit.dart';
import 'package:masjid/feature/recitation/presentation/pages/qr_scanner_page.dart';
import 'package:masjid/feature/recitation/widgets/lookup_dialogs.dart';
import 'package:masjid/feature/recitation/widgets/or_divider.dart';
import 'package:masjid/feature/recitation/widgets/qr_scan_card.dart';
import 'package:masjid/feature/recitation/widgets/student_id_input_field.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

typedef _Lookup = StudentLookupCubit<FoundStudent>;
typedef _LookupState = LookupState<FoundStudent>;

/// Finds a student by card or code, then records a recitation.
class RecitationPage extends StatelessWidget {
  const RecitationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _Lookup(getIt<StudentLookupRepository>().byCode),
      child: const _RecitationView(),
    );
  }
}

class _RecitationView extends StatefulWidget {
  const _RecitationView();

  @override
  State<_RecitationView> createState() => _RecitationViewState();
}

class _RecitationViewState extends State<_RecitationView> {
  final _code = TextEditingController();

  _Lookup get _cubit => context.read();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await scanStudentCode(context);
    if (code != null && mounted) await _cubit.lookup(code);
  }

  Future<void> _onState(BuildContext context, _LookupState state) async {
    switch (state) {
      case LookupFound(:final student) when student.canRecite:
        _code.clear();
        await context.push(
          Routes.recitationForm,
          extra: RecitationFormArgs(
            studentId: student.studentId,
            studentName: student.studentName,
            circleId: student.circleId,
            cycleId: student.cycleId,
            points: student.points,
          ),
        );
      case LookupFound(:final student):
        final choice = await showOtherCircle(
          context,
          studentName: student.studentName,
          circleName: student.circleName,
        );
        if (choice != null && mounted) await _scan();
      case LookupFailed(:final failure, :final code):
        final choice = await showLookupFailure(context, failure);
        if (!mounted) return;
        if (choice == LookupChoice.retry) await _cubit.lookup(code);
        if (choice == LookupChoice.scanAnother) await _scan();
      case LookupIdle() || LookupSearching():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // For someone who only recites, this is the home screen.
    final isHome =
        RouteAccess.homeFor(UserSession.access) == Routes.generalRecitation;
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: PageAppBar(
        title: 'تسجيل تسميع',
        actions: [
          const NotificationBell(),
          const SyncBadge(),
          HomeMenu(canSignOut: isHome),
        ],
      ),
      body: BlocConsumer<_Lookup, _LookupState>(
        listener: _onState,
        builder: (context, state) => Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.md.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QrScanCard(onTap: _scan),
                AppSpacing.lg.sbH,
                const OrDivider(),
                AppSpacing.lg.sbH,
                Container(
                  padding: EdgeInsets.all(AppSpacing.md.r),
                  decoration: BoxDecoration(
                    color: context.colors.card,
                    borderRadius: BorderRadius.circular(AppRadius.lg.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StudentIdInputField(controller: _code),
                      AppSpacing.md.sbH,
                      AppButton(
                        label: 'متابعة',
                        loading: state is LookupSearching,
                        onPressed: () => _cubit.lookup(_code.text),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const MainTeacherNavBar(
        current: HomeArea.recitation,
      ),
    );
  }
}
