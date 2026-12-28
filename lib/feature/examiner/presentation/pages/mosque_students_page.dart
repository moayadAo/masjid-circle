import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/feature/examiner/data/models/examiner_student_model.dart';
import 'package:masjid/feature/examiner/data_source/remote/examiner_service.dart';
import 'package:masjid/feature/examiner/presentation/cubit/examiner_students_cubit.dart';
import 'package:masjid/feature/examiner/presentation/widgets/students/student_card.dart';
import 'package:masjid/feature/examiner/presentation/widgets/students/student_search_field.dart';
import 'package:masjid/feature/recitation/presentation/cubit/student_lookup_cubit.dart';
import 'package:masjid/feature/recitation/widgets/lookup_dialogs.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/qr_scanner_page.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

typedef _Lookup = StudentLookupCubit<ExaminerStudentModel>;
typedef _LookupState = LookupState<ExaminerStudentModel>;

class MosqueStudentsPage extends StatelessWidget {
  const MosqueStudentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ExaminerStudentsCubit(service: getIt())..load(),
        ),
        BlocProvider(
          create: (context) => _Lookup(
            (code) => getIt<ExaminerService>().getStudentByBarcode(
              publicCode: code,
              includeInactive: context
                  .read<ExaminerStudentsCubit>()
                  .includeInactive,
            ),
          ),
        ),
      ],
      child: const _MosqueStudentsView(),
    );
  }
}

class _MosqueStudentsView extends StatefulWidget {
  const _MosqueStudentsView();

  @override
  State<_MosqueStudentsView> createState() => _MosqueStudentsViewState();
}

class _MosqueStudentsViewState extends State<_MosqueStudentsView> {
  final _search = TextEditingController();

  _Lookup get _lookup => context.read();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openStudent(ExaminerStudentModel student) => context.pushNamed(
    Routes.studentJuzExams,
    pathParameters: {'studentId': '${student.id}'},
    extra: student,
  );

  Future<void> _scan() async {
    final code = await scanCode(context, title: 'مسح رمز الطالب');
    if (code != null && mounted) await _lookup.lookup(code);
  }

  Future<void> _onLookup(BuildContext context, _LookupState state) async {
    switch (state) {
      case LookupFound(:final student):
        await _openStudent(student);
      case LookupFailed(:final failure, :final code):
        final choice = await showLookupFailure(context, failure);
        if (!mounted) return;
        if (choice == LookupChoice.retry) await _lookup.lookup(code);
        if (choice == LookupChoice.scanAnother) await _scan();
      case LookupIdle() || LookupSearching():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ExaminerStudentsCubit>();
    return BlocListener<_Lookup, _LookupState>(
      listener: _onLookup,
      child: ListStateView(
        state: cubit.state,
        onRefresh: cubit.refresh,
        onLoadMore: cubit.loadMore,
        loading: const LoadingIndicator(),
        emptyText: cubit.isSearching
            ? 'لا يوجد طالب بهذا الاسم'
            : 'لا يوجد طلاب في الدورة الحالية',
        spacing: AppSpacing.sm,
        grouped: true,
        header: Column(
          children: [
            AppButton(
              label: 'مسح بطاقة الطالب',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: _scan,
            ),
            const SizedBox(height: AppSpacing.sm),
            StudentSearchField(
              controller: _search,
              onName: cubit.search,
              onCode: _lookup.lookup,
            ),
            _InactiveSwitch(cubit: cubit),
          ],
        ),
        itemBuilder: (_, student) =>
            StudentCard(student: student, onTap: () => _openStudent(student)),
      ),
    );
  }
}

/// Asking without the permission is refused, so the switch is not shown.
class _InactiveSwitch extends StatelessWidget {
  const _InactiveSwitch({required this.cubit});

  final ExaminerStudentsCubit cubit;

  @override
  Widget build(BuildContext context) => AccessBuilder(
    builder: (context, access) => access.hasPermission('show archived students')
        ? SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('عرض غير النشطين', style: AppTextStyle.bodyMd(context)),
            value: cubit.includeInactive,
            onChanged: (show) => cubit.showInactive(show: show),
          )
        : const SizedBox.shrink(),
  );
}
