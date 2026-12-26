import 'package:flutter/widgets.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/widgets/core_scope.dart';

/// Shows why something failed. When the server broke, it offers to report it.
void showFailure(BuildContext context, Failure failure) {
  final report = failure is ServerFailure
      ? CoreScope.of(context).reportAction(context, failure.errorCode)
      : null;
  AppToast.error(
    context,
    failure.message,
    action: report == null ? null : (label: 'إبلاغ', onPressed: report),
  );
}
