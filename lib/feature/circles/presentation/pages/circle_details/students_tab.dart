import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/access/access_builder.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/lists/list_state.dart';
import 'package:masjid/core/local_db/app_database.dart';
import 'package:masjid/core/widgets/list_state_view.dart';
import 'package:masjid/feature/circles/presentation/cubit/circles_cubit.dart';
import 'package:masjid/feature/circles/presentation/pages/student_list_item_widget.dart';
import 'package:masjid/feature/circles/widgets/student_list_item_shimmer.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/routing/app_router.dart';

class StudentsTab extends StatelessWidget {
  const StudentsTab({super.key, this.showProfiles = true});

  /// Off in a circle the teacher only helps in.
  final bool showProfiles;

  void _openRecitationForm(
    BuildContext context,
    LocalStudent student,
    int? cycleId,
  ) {
    if (cycleId == null) {
      AppToast.warning(context, 'لا توجد دورة فعّالة حاليًا');
      return;
    }
    context.push(
      Routes.recitationForm,
      extra: RecitationFormArgs(
        studentId: student.id,
        studentName: student.fullName,
        circleId: student.circleId,
        cycleId: cycleId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CircleStudentsCubit, ListState<LocalStudent>>(
      builder: (context, state) => ListStateView(
        state: state,
        onRefresh: context.read<CircleStudentsCubit>().refresh,
        loading: const StudentListShimmer(),
        emptyText: 'لا يوجد طلاب في هذه الحلقة',
        spacing: AppSpacing.sm,
        itemBuilder: (_, student) => AccessBuilder(
          builder: (context, access) => StudentListItemWidget(
            student: student,
            canOpenProfile:
                showProfiles && access.hasFeature('mobile_student_profile'),
            onRecite: access.can('can_create_recitation')
                ? () => _openRecitationForm(context, student, access.cycleId)
                : null,
          ),
        ),
      ),
    );
  }
}
