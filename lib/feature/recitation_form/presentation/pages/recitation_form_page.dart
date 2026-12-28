import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/user_session/user_session.dart';
import 'package:masjid/core/widgets/save_feedback.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/data/remote/surah_local_service.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_cubit.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/ayahs_recitation_tab.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/pages_recitation_tab.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recent_recitations.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_form_header.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_type_tab_bar.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/surah_picker_bottom_sheet.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/surah_recitation_tab.dart';
import 'package:masjid/shared/ui/day_field.dart';
import 'package:masjid/shared/ui/notes_field.dart';
import 'package:masjid/shared/ui/rating_choice.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/app_card.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/form_errors.dart';

/// Records a recitation, or changes one.
class RecitationFormPage extends StatelessWidget {
  const RecitationFormPage({super.key, required this.args});

  final RecitationFormArgs args;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          RecitationFormCubit(repository: getIt(), args: args)
            ..start(surahs: getIt<SurahLocalService>().getSurahs),
      child: _RecitationFormView(args: args),
    );
  }
}

class _RecitationFormView extends StatefulWidget {
  const _RecitationFormView({required this.args});

  final RecitationFormArgs args;

  @override
  State<_RecitationFormView> createState() => _RecitationFormViewState();
}

class _RecitationFormViewState extends State<_RecitationFormView> {
  late final _notes = TextEditingController(text: widget.args.initial?.notes);
  late DateTime _date =
      DateTime.tryParse(widget.args.initial?.recitedAt ?? '') ??
      getIt<SyncEngine>().now().toLocal();

  RecitationFormCubit get _cubit => context.read();
  bool get _isEdit => widget.args.edits != null;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _submit() =>
      _cubit.submit(recitedAt: isoDate(_date), notes: _notes.text);

  void _onDate(DateTime date) {
    setState(() => _date = date);
    _cubit.fieldEdited('recited_at');
  }

  Future<void> _pickSurah() async {
    final cubit = _cubit;
    final surah = await showSurahPickerBottomSheet(
      context,
      currentSurah: cubit.state.surah,
    );
    if (surah != null && !cubit.isClosed) cubit.selectSurah(surah);
  }

  void _onOutcome(BuildContext context, RecitationFormState state) {
    final outcome = state.outcome;
    if (outcome == null) return;
    showSaveOutcome(
      context,
      outcome,
      saved: _isEdit ? 'تم تعديل التسميع' : 'تم تسجيل التسميع',
    );
    if (state.submissionStatus == RecitationSubmissionStatus.success) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      child: Material(
        color: context.colors.background,
        child: SafeArea(
          top: false,
          child: BlocConsumer<RecitationFormCubit, RecitationFormState>(
            listener: _onOutcome,
            builder: (context, state) => Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.xs,
                    AppSpacing.xs,
                    AppSpacing.md,
                    0,
                  ),
                  child: RecitationFormHeader(
                    studentName: widget.args.studentName,
                    points: widget.args.points,
                    title: _isEdit ? 'تعديل التسميع' : 'تسجيل تسميع جديد',
                    onClose: () => Navigator.pop(context),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: _fields(state),
                  ),
                ),
                // In sight from the first moment, not below the notes.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: AppButton(
                    label: _isEdit ? 'حفظ التعديل' : 'حفظ التسميع',
                    loading: state.isSaving,
                    onPressed: state.canSubmit ? _submit : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(RecitationFormState state) {
    final errors = state.fieldErrors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormFailureBanner(
          failure: state.failure,
          visibleFields: state.visibleFields,
          onRetry: _submit,
        ),
        if (!_isEdit && UserSession.can('can_view_recitations'))
          RecentRecitations(
            studentId: widget.args.studentId,
            chosen: state.selectedTab == RecitationFormTab.pages
                ? state.pages
                : null,
            onFound: _cubit.suggestPages,
            onContinue: (pages) => _cubit
              ..changeTab(RecitationFormTab.pages)
              ..updatePages(pages),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RecitationTypeTabBar(
                selectedTab: state.selectedTab,
                onChanged: _cubit.changeTab,
              ),
              const SizedBox(height: AppSpacing.md),
              switch (state.selectedTab) {
                RecitationFormTab.pages => PagesRecitationTab(
                  range: state.pages,
                  onChanged: _cubit.updatePages,
                  errors: errors,
                ),
                RecitationFormTab.ayahs => AyahsRecitationTab(
                  surah: state.surah,
                  from: state.fromAyah,
                  to: state.toAyah,
                  onSurahTap: _pickSurah,
                  onChanged: _cubit.updateAyahs,
                  errors: errors,
                ),
                RecitationFormTab.surah => FieldErrorSlot(
                  error: errors['surah_id'],
                  child: SurahRecitationTab(
                    selectedSurah: state.surah,
                    onTap: _pickSurah,
                  ),
                ),
              },
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('التقييم', style: AppTextStyle.row(context)),
        const SizedBox(height: AppSpacing.sm),
        FieldErrorSlot(
          error: errors['rating'],
          child: RatingChoice(
            value: state.rating?.apiValue,
            onChanged: (rating) =>
                _cubit.selectRating(RecitationRating.of(rating)!),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppGroup(
          children: [
            GroupErrorSlot(
              error: errors['recited_at'],
              child: DayField(
                label: 'تاريخ التسميع',
                date: _date,
                onChanged: _onDate,
              ),
            ),
            GroupErrorSlot(
              error: errors['notes'],
              child: NotesField(
                controller: _notes,
                mustShow: errors['notes'] != null,
                onChanged: (_) => _cubit.fieldEdited('notes'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
