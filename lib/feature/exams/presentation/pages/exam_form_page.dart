import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/sync/sync_engine.dart';
import 'package:masjid/core/widgets/save_feedback.dart';
import 'package:masjid/feature/exams/data/model/exam.dart';
import 'package:masjid/feature/exams/data/model/exam_form_args.dart';
import 'package:masjid/feature/exams/presentation/cubit/exam_form_cubit.dart';
import 'package:masjid/feature/exams/widgets/exam_form_fields.dart';
import 'package:masjid/shared/ui/day_field.dart';
import 'package:masjid/shared/ui/notes_field.dart';
import 'package:masjid/shared/ui/rating_choice.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/error/form_failure.dart';
import 'package:masjid_core/ui/rating_badge.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:masjid_core/widgets/failure_toast.dart';
import 'package:masjid_core/widgets/form_errors.dart';
import 'package:masjid_core/widgets/labeled_field.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';

/// Records an exam of either type, or corrects one. Pops true once saved.
class ExamFormPage extends StatelessWidget {
  const ExamFormPage({super.key, required this.args});

  final ExamFormArgs args;

  void _onState(BuildContext context, ExamFormState state) {
    if (state.outcome case final outcome?) {
      showSaveOutcome(context, outcome, saved: 'تم حفظ الاختبار');
      Navigator.pop(context, true);
    } else if (state.failure case final failure? when failure.toast != null) {
      showFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final verb = args.edits != null || args.replaces != null
        ? 'تعديل'
        : 'تسجيل';
    return BlocProvider(
      create: (_) => ExamFormCubit(
        repository: getIt(),
        args: args,
        // The server refuses a day it has not reached yet.
        now: () => getIt<SyncEngine>().now().toLocal(),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: PageAppBar(title: '$verb ${args.type.label}'),
          body: BlocConsumer<ExamFormCubit, ExamFormState>(
            listenWhen: (before, now) =>
                before.outcome != now.outcome || before.failure != now.failure,
            listener: _onState,
            builder: (context, state) => _Form(args: args, state: state),
          ),
        ),
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.args, required this.state});

  final ExamFormArgs args;
  final ExamFormState state;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _notes = TextEditingController(text: widget.state.draft.notes);

  ExamFormArgs get args => widget.args;
  ExamFormState get state => widget.state;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExamFormCubit>();
    final draft = state.draft;
    final errors = state.errors;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(args.studentName, style: AppTextStyle.title(context)),
          if (args.circleName case final circle?)
            Text(circle, style: AppTextStyle.caption(context)),
          const SizedBox(height: AppSpacing.lg),
          FormFailureBanner(
            failure: state.failure,
            visibleFields: draft.fields,
            onRetry: cubit.save,
          ),
          IgnorePointer(
            ignoring: state.saving,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...switch (args.type) {
                  ExamType.juz => _juzFields(cubit),
                  ExamType.awqaf => _awqafFields(cubit),
                },
                AppGroup(
                  children: [
                    GroupErrorSlot(
                      error: errors['passed_at'],
                      child: DayField(
                        label: 'تاريخ الاختبار',
                        date: draft.passedAt,
                        onChanged: (day) => cubit.edit(
                          'passed_at',
                          (draft) => draft.copyWith(passedAt: day),
                        ),
                      ),
                    ),
                    GroupErrorSlot(
                      error: errors['notes'],
                      child: NotesField(
                        controller: _notes,
                        label: draft.needsNotes ? 'ملاحظة (مطلوبة)' : 'ملاحظة',
                        mustShow: draft.needsNotes || errors['notes'] != null,
                        maxLength: 1000,
                        onChanged: (text) => cubit.edit(
                          'notes',
                          (draft) => draft.copyWith(notes: text),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
          AppButton(
            label: 'حفظ الاختبار',
            loading: state.saving,
            onPressed: cubit.save,
          ),
        ],
      ),
    );
  }

  List<Widget> _juzFields(ExamFormCubit cubit) => [
    LabeledField(
      label: 'الجزء',
      error: state.errors['juz_number'],
      child: JuzDropdown(
        value: state.draft.toJuz,
        onChanged: (juz) =>
            cubit.edit('juz_number', (draft) => draft.copyWith(toJuz: juz)),
      ),
    ),
    LabeledField(
      label: 'التقييم',
      error: state.errors['rating'],
      child: RatingChoice(
        value: state.draft.rating?.code,
        onChanged: (code) => cubit.edit(
          'rating',
          (draft) => draft.copyWith(rating: ExamRating.parse(code)),
        ),
      ),
    ),
  ];

  List<Widget> _awqafFields(ExamFormCubit cubit) {
    final draft = state.draft;
    final errors = state.errors;
    return [
      _pair(
        LabeledField(
          label: 'من الجزء',
          error: errors['from_juz'],
          child: JuzDropdown(
            value: draft.fromJuz,
            onChanged: (juz) =>
                cubit.edit('from_juz', (draft) => draft.copyWith(fromJuz: juz)),
          ),
        ),
        LabeledField(
          label: 'إلى الجزء',
          error: errors['to_juz'],
          child: JuzDropdown(
            value: draft.toJuz,
            onChanged: (juz) =>
                cubit.edit('to_juz', (draft) => draft.copyWith(toJuz: juz)),
          ),
        ),
      ),
      _pair(
        LabeledField(
          label: 'الدرجة',
          error: errors['score'],
          child: PlainTextField(
            initial: draft.score,
            maxLength: 6,
            isNumber: true,
            onChanged: (text) =>
                cubit.edit('score', (draft) => draft.copyWith(score: text)),
          ),
        ),
        LabeledField(
          label: 'من',
          error: errors['max_score'],
          child: PlainTextField(
            initial: draft.maxScore,
            maxLength: 6,
            isNumber: true,
            onChanged: (text) => cubit.edit(
              'max_score',
              (draft) => draft.copyWith(maxScore: text),
            ),
          ),
        ),
      ),
      if (draft.expectedRating case final rating?)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('التقييم المتوقع'),
              RatingBadge(rating: rating.code),
            ],
          ),
        ),
      LabeledField(
        label: 'اسم المختبِر في الأوقاف',
        error: errors['examiner_name'],
        child: PlainTextField(
          initial: draft.examinerName,
          maxLength: 150,
          onChanged: (text) => cubit.edit(
            'examiner_name',
            (draft) => draft.copyWith(examinerName: text),
          ),
        ),
      ),
      LabeledField(
        label: 'المستوى (اختياري)',
        error: errors['level'],
        child: PlainTextField(
          initial: draft.level,
          maxLength: 50,
          hint: 'مثال: 5 أجزاء',
          onChanged: (text) =>
              cubit.edit('level', (draft) => draft.copyWith(level: text)),
        ),
      ),
      LabeledField(
        label: 'رقم الشهادة (اختياري)',
        error: errors['certificate_no'],
        child: PlainTextField(
          initial: draft.certificateNo,
          maxLength: 50,
          onChanged: (text) => cubit.edit(
            'certificate_no',
            (draft) => draft.copyWith(certificateNo: text),
          ),
        ),
      ),
    ];
  }

  static Widget _pair(Widget first, Widget second) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: first),
      const SizedBox(width: AppSpacing.md),
      Expanded(child: second),
    ],
  );
}
