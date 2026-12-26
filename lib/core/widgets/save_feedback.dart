import 'package:flutter/widgets.dart';
import 'package:masjid/core/sync/save_outcome.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/error/form_failure.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/failure_toast.dart';

/// Tells the user what became of a save, in the same words everywhere.
///
/// A refusal is shown by the form itself, except for what no field can show.
void showSaveOutcome(
  BuildContext context,
  SaveOutcome outcome, {
  required String saved,
}) {
  switch (outcome) {
    case SaveApplied(skippedRecords: 0):
      AppToast.success(context, saved);
    case SaveApplied(:final skippedRecords):
      final students = arabicCount(
        skippedRecords,
        one: 'طالب واحد',
        two: 'طالبين',
        few: 'طلاب',
        many: 'طالبًا',
      );
      AppToast.warning(
        context,
        'حُفظ، ما عدا $students لم يعودوا في هذه الحلقة.',
      );
    case SaveQueued():
      AppToast.info(context, 'حُفظ على الجهاز، وسيُرسل عند عودة الاتصال.');
    case SaveConflicted():
      AppToast.warning(
        context,
        'عدّل شخص آخر البيانات نفسها. اختر القيمة الصحيحة من مركز المزامنة.',
      );
    case SaveRefused(:final failure):
      if (failure.toast != null) showFailure(context, failure);
  }
}
