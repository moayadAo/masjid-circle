import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/widgets/offline_notice.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/presentation/cubit/exams_cubit.dart';
import 'package:masjid/feature/exams/widgets/exam_card.dart';
import 'package:masjid/routing/app_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/notice_strip.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

/// The student's latest exams on their profile, for the [ExamsCubit] above it.
class StudentExamsSection extends StatelessWidget {
  const StudentExamsSection({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  static const shown = 5;

  final int studentId;
  final String studentName;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ExamsCubit, ListState<Exam>>(
        builder: (context, state) {
          final exams = state.items;
          final failure = state.failure;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                'الاختبارات',
                trailing: exams == null || exams.isEmpty
                    ? null
                    : TextButton(
                        onPressed: () => context.push(
                          Routes.studentExamsPath(studentId),
                          extra: studentName,
                        ),
                        child: const Text('عرض الكل'),
                      ),
              ),
              if (failure != null) ...[
                if (failure.isUnreachable)
                  const OfflineNotice()
                else
                  NoticeStrip(icon: Icons.info_outline, text: failure.message),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (exams == null && failure == null)
                const LoadingIndicator()
              else if (exams == null)
                TextButton(
                  onPressed: context.read<ExamsCubit>().load,
                  child: const Text('إعادة المحاولة'),
                )
              else if (exams.isEmpty)
                Text(
                  'لا توجد اختبارات بعد',
                  style: AppTextStyle.caption(context),
                )
              else
                AppGroup(
                  children: [
                    for (final exam in exams.take(shown))
                      ExamCard(exam: exam, showStudent: false),
                  ],
                ),
            ],
          );
        },
      );
}
