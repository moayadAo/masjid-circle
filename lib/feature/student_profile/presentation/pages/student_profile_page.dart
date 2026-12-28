import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/student_exams_section.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/feature/student_profile/data_source/model/student_detail_model.dart';
import 'package:masjid/feature/student_profile/data_source/remote/student_profile_service.dart';
import 'package:masjid/feature/student_profile/widgets/info_row.dart';
import 'package:masjid/feature/student_profile/widgets/phone_row.dart';
import 'package:masjid/feature/student_profile/widgets/student_points_section.dart';
import 'package:masjid/feature/student_profile/widgets/student_profile_header.dart';
import 'package:masjid/feature/student_profile/widgets/student_profile_shimmer.dart';
import 'package:masjid/feature/student_profile/widgets/student_recitations_section.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/format/day_label.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_core/widgets/states/error_view.dart';

typedef _StudentCubit = RemoteCubit<StudentDetailModel>;

class StudentProfilePage extends StatelessWidget {
  final int studentId;

  const StudentProfilePage({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => _StudentCubit(
            () => getIt<StudentProfileService>().getStudentDetail(
              studentId: studentId,
            ),
          )..load(),
        ),
        BlocProvider(
          create: (_) => RecitationsCubit.student(
            repository: getIt(),
            studentId: studentId,
          )..load(),
        ),
        BlocProvider(
          create: (_) =>
              ExamsCubit(repository: getIt(), scope: OwnStudentExams(studentId))
                ..load(),
        ),
      ],
      child: const _StudentProfileView(),
    );
  }
}

class _StudentProfileView extends StatefulWidget {
  const _StudentProfileView();

  @override
  State<_StudentProfileView> createState() => _StudentProfileViewState();
}

class _StudentProfileViewState extends State<_StudentProfileView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      context.read<RecitationsCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: BlocBuilder<_StudentCubit, RemoteState<StudentDetailModel>>(
          builder: (context, state) {
            if (state.data case final student?) {
              return _StudentProfileScaffold(
                student: student,
                scrollController: _scrollController,
              );
            }
            return switch (state.failure) {
              final failure? => _ErrorScaffold(
                failure: failure,
                onRetry: context.read<_StudentCubit>().load,
              ),
              null => const _LoadingScaffold(),
            };
          },
        ),
      ),
    );
  }
}

// ── Scaffold variants ─────────────────────────────────────────────────────────

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: const PageAppBar(title: 'ملف الطالب'),
      body: const StudentProfileShimmer(),
    );
  }
}

class _ErrorScaffold extends StatelessWidget {
  final Failure failure;
  final VoidCallback onRetry;

  const _ErrorScaffold({required this.failure, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: const PageAppBar(title: 'ملف الطالب'),
      // The recitations are on this phone even when the profile is not.
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ErrorView(failure: failure, onRetry: onRetry),
          const StudentRecitationsSection(),
        ],
      ),
    );
  }
}

bool _seesExams(AccessContext access) =>
    RouteAccess.allows(Routes.studentExams, access);

class _StudentProfileScaffold extends StatelessWidget {
  final StudentDetailModel student;
  final ScrollController scrollController;

  const _StudentProfileScaffold({
    required this.student,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: PageAppBar(title: student.fullName),
      body: RefreshIndicator(
        color: context.colors.primary,
        onRefresh: () => Future.wait([
          context.read<_StudentCubit>().load(),
          context.read<RecitationsCubit>().refresh(),
          if (_seesExams(UserSession.access))
            context.read<ExamsCubit>().refresh(),
        ]),
        child: SingleChildScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StudentProfileHeader(student: student),
              const SizedBox(height: AppSpacing.md),

              if (student.points case final points?) ...[
                StudentPointsSection(
                  studentId: student.id,
                  studentName: student.fullName,
                  points: points,
                  onChanged: context.read<_StudentCubit>().load,
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              _Phones(student: student),
              _About(student: student),
              const SizedBox(height: AppSpacing.md),

              AccessBuilder(
                builder: (_, access) => _seesExams(access)
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        child: StudentExamsSection(
                          studentId: student.id,
                          studentName: student.fullName,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              const StudentRecitationsSection(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The family's numbers come before everything else about them: they are what a
/// teacher opens this page for in a hurry.
class _Phones extends StatelessWidget {
  const _Phones({required this.student});

  final StudentDetailModel student;

  @override
  Widget build(BuildContext context) {
    final phones = {
      'جوال الأب': ?student.fatherPhone,
      'جوال الأم': ?student.motherPhone,
      'جوال الطالب': ?student.studentPhone,
    };
    if (phones.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppGroup(
        children: [
          for (final MapEntry(key: label, value: phone) in phones.entries)
            PhoneRow(label: label, phone: phone),
        ],
      ),
    );
  }
}

/// What seldom changes, closed until someone asks for it.
class _About extends StatelessWidget {
  const _About({required this.student});

  final StudentDetailModel student;

  @override
  Widget build(BuildContext context) => AppGroup(
    children: [
      ExpansionTile(
        title: Text('بيانات الطالب والأهل', style: AppTextStyle.row(context)),
        shape: const Border(),
        children: [
          if (student.nickname case final nickname?)
            InfoRow(label: 'الكنية', value: nickname),
          if (student.birthDate case final date?)
            InfoRow(label: 'تاريخ الميلاد', value: writtenDate(date)),
          InfoRow(label: 'المرحلة الدراسية', value: student.schoolGradeLabel),
          if (student.hasAddress)
            InfoRow(label: 'العنوان', value: student.address!),
          if (student.hasNotes)
            InfoRow(label: 'ملاحظات', value: student.notes!),
          if (student.fatherName.isNotEmpty)
            InfoRow(label: 'اسم الأب', value: student.fatherName),
          if (student.motherName case final mother?)
            InfoRow(label: 'اسم الأم', value: mother),
          if (student.hasFatherJob)
            InfoRow(label: 'مهنة الأب', value: student.fatherJob!),
          if (student.guardianStatus != null)
            InfoRow(
              label: 'الحالة الأسرية',
              value: student.guardianStatusLabel,
            ),
        ],
      ),
    ],
  );
}
