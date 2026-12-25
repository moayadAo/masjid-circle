import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/format/arabic_format.dart';
import 'package:masjid/core/widgets/form_errors.dart';
import 'package:masjid/core/widgets/save_feedback.dart';
import 'package:masjid/feature/recitation_form/data/models/recitation_form_args.dart';
import 'package:masjid/feature/recitation_form/data/remote/surah_local_service.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_cubit.dart';
import 'package:masjid/feature/recitation_form/presentation/cubit/recitation_form_state.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/ayahs_recitation_tab.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/notes_field.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/pages_recitation_tab.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/rating_selector.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_confirm_button.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_form_header.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recitation_type_tab_bar.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/recited_date_field.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/surah_picker_bottom_sheet.dart';
import 'package:masjid/feature/recitation_form/presentation/widgets/surah_recitation_tab.dart';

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
      DateTime.tryParse(widget.args.initial?.recitedAt ?? '') ?? DateTime.now();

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
        color: AppColor.background,
        child: SafeArea(
          top: false,
          child: BlocConsumer<RecitationFormCubit, RecitationFormState>(
            listener: _onOutcome,
            builder: (context, state) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md.w,
                AppSpacing.md.h,
                AppSpacing.md.w,
                AppSpacing.lg.h,
              ),
              child: _fields(state),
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
        RecitationFormHeader(
          studentName: widget.args.studentName,
          points: widget.args.points,
          title: _isEdit ? 'تعديل التسميع' : 'تسجيل تسميع جديد',
          onClose: () => Navigator.pop(context),
        ),
        AppSpacing.lg.sbH,
        FormFailureBanner(
          failure: state.failure,
          visibleFields: state.visibleFields,
          onRetry: _submit,
        ),
        RecitationTypeTabBar(
          selectedTab: state.selectedTab,
          onChanged: _cubit.changeTab,
        ),
        AppSpacing.lg.sbH,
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
        AppSpacing.lg.sbH,
        FieldErrorSlot(
          error: errors['recited_at'],
          child: RecitedDateField(date: _date, onChanged: _onDate),
        ),
        AppSpacing.lg.sbH,
        FieldErrorSlot(
          error: errors['rating'],
          child: RatingSelector(
            selected: state.rating,
            onChanged: _cubit.selectRating,
          ),
        ),
        AppSpacing.lg.sbH,
        FieldErrorSlot(
          error: errors['notes'],
          child: NotesField(
            controller: _notes,
            onChanged: (_) => _cubit.fieldEdited('notes'),
          ),
        ),
        AppSpacing.lg.sbH,
        RecitationConfirmButton(
          isLoading: state.isSaving,
          onPressed: state.canSubmit ? _submit : null,
        ),
      ],
    );
  }
}
