import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/app_error_widget.dart';
import 'package:masjid/core/widgets/page_app_bar.dart';
import 'package:masjid/feature/exams/data/model/exam_filter.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/student_exams_section.dart';
import 'package:masjid/feature/recitation/presentation/cubit/recitations_cubit.dart';
import 'package:masjid/feature/student_profile/data_source/model/student_detail_model.dart';
import 'package:masjid/feature/student_profile/data_source/remote/student_profile_service.dart';

import 'package:masjid/feature/student_profile/widgets/info_row.dart';
import 'package:masjid/feature/student_profile/widgets/phone_row.dart';
import 'package:masjid/feature/student_profile/widgets/student_info_card.dart';
import 'package:masjid/feature/student_profile/widgets/student_points_section.dart';
import 'package:masjid/feature/student_profile/widgets/student_profile_header.dart';
import 'package:masjid/feature/student_profile/widgets/student_profile_shimmer.dart';
import 'package:masjid/feature/student_profile/widgets/student_recitations_section.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid/routing/route_access.dart';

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
        backgroundColor: AppColor.background,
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
                message: failure.message,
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
    return const Scaffold(
      backgroundColor: AppColor.background,
      appBar: PageAppBar(title: 'ملف الطالب'),
      body: StudentProfileShimmer(),
    );
  }
}

class _ErrorScaffold extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorScaffold({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: const PageAppBar(title: 'ملف الطالب'),
      // The recitations are on this phone even when the profile is not.
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppErrorWidget(message: message, onRetry: onRetry),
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
    return NestedScrollView(
      controller: scrollController,
      headerSliverBuilder: (context, _) => [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppColor.surfaceContainerLowest,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColor.primary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            student.fullName,
            style: AppTextStyle.headlineMd(
              context,
            ).copyWith(color: AppColor.primary, fontSize: 17),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
      body: RefreshIndicator(
        color: AppColor.primary,
        onRefresh: () => Future.wait([
          context.read<_StudentCubit>().load(),
          context.read<RecitationsCubit>().refresh(),
          if (_seesExams(UserSession.access))
            context.read<ExamsCubit>().refresh(),
        ]),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Profile header ────────────────────────────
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

              // ── Personal info card ────────────────────────
              _PersonalInfoCard(student: student),
              const SizedBox(height: AppSpacing.sm),

              // ── Guardian info card ────────────────────────
              _GuardianInfoCard(student: student),
              const SizedBox(height: AppSpacing.sm),

              // ── Contact card ──────────────────────────────
              _ContactCard(student: student),
              const SizedBox(height: AppSpacing.lg),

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

              // ── Recitations section ───────────────────────
              const StudentRecitationsSection(),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Info card implementations ────────────────────────────────────────────────

class _PersonalInfoCard extends StatelessWidget {
  final StudentDetailModel student;
  const _PersonalInfoCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return StudentInfoCard(
      icon: Icons.person_outline_rounded,
      title: 'المعلومات الشخصية',
      accentColor: AppColor.primaryContainer,
      iconBg: AppColor.primaryFixed,
      iconFg: AppColor.primary,
      children: [
        if (student.nickname != null)
          InfoRow(label: 'الكنية', value: student.nickname!),
        if (student.birthDate != null)
          InfoRow(label: 'تاريخ الميلاد', value: student.birthDate!),
        InfoRow(label: 'المرحلة الدراسية', value: student.schoolGradeLabel),
        if (student.hasAddress)
          InfoRow(label: 'العنوان', value: student.address!),
        if (student.hasNotes) InfoRow(label: 'ملاحظات', value: student.notes!),
      ],
    );
  }
}

class _GuardianInfoCard extends StatelessWidget {
  final StudentDetailModel student;
  const _GuardianInfoCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return StudentInfoCard(
      icon: Icons.family_restroom_rounded,
      title: 'بيانات الأهل',
      accentColor: AppColor.secondary,
      iconBg: AppColor.secondaryContainer,
      iconFg: AppColor.secondary,
      children: [
        if (student.fatherName.isNotEmpty)
          InfoRow(label: 'اسم الأب', value: student.fatherName),
        if (student.motherName != null)
          InfoRow(label: 'اسم الأم', value: student.motherName!),
        if (student.hasFatherJob)
          InfoRow(label: 'مهنة الأب', value: student.fatherJob!),
        if (student.guardianStatus != null)
          InfoRow(label: 'الحالة الأسرية', value: student.guardianStatusLabel),
      ],
    );
  }
}

class _ContactCard extends StatelessWidget {
  final StudentDetailModel student;
  const _ContactCard({required this.student});

  @override
  Widget build(BuildContext context) {
    final hasAny =
        student.fatherPhone != null ||
        student.motherPhone != null ||
        student.studentPhone != null;

    if (!hasAny) return const SizedBox.shrink();

    return StudentInfoCard(
      icon: Icons.contact_phone_outlined,
      title: 'معلومات التواصل',
      accentColor: AppColor.tertiary,
      iconBg: AppColor.tertiaryFixed,
      iconFg: AppColor.tertiary,
      children: [
        if (student.fatherPhone != null)
          PhoneRow(label: 'جوال الأب', phone: student.fatherPhone!),
        if (student.motherPhone != null)
          PhoneRow(label: 'جوال الأم', phone: student.motherPhone!),
        if (student.studentPhone != null)
          PhoneRow(label: 'جوال الطالب', phone: student.studentPhone!),
      ],
    );
  }
}
