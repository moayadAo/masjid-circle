import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/bug_report/data/model/bug_report_draft.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';
import 'package:masjid/feature/bug_report/data/screenshot_picker.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/error/form_failure.dart';
import 'package:masjid_core/error/submit_cooldown.dart';

@immutable
class BugReportState {
  const BugReportState({
    this.draft,
    this.sending = false,
    this.coolingDown = false,
    this.showErrors = false,
    this.failure,
    this.screenshotProblem,
    this.sent,
    this.isQueued = false,
  });

  static const fields = {'description', 'steps', 'screenshot'};

  /// Null until the draft of last time was looked for.
  final BugReportDraft? draft;
  final bool sending;
  final bool coolingDown;

  /// The user tried to send, so say what is missing.
  final bool showErrors;
  final Failure? failure;
  final String? screenshotProblem;
  final SentBugReport? sent;

  /// It will be sent later, by itself.
  final bool isQueued;

  bool get canSend => draft != null && !sending && !coolingDown;
  bool get canSendLater => failure?.isUnreachable ?? false;

  Map<String, String> get errors => {
    ...?failure?.errorsFor(fields),
    if (showErrors) 'description': ?draft?.descriptionError,
    'screenshot': ?screenshotProblem,
  };

  BugReportState copyWith({
    BugReportDraft? draft,
    bool? sending,
    bool? coolingDown,
    bool? showErrors,
    Failure? Function()? failure,
    String? Function()? screenshotProblem,
    SentBugReport? sent,
    bool? isQueued,
  }) => BugReportState(
    draft: draft ?? this.draft,
    sending: sending ?? this.sending,
    coolingDown: coolingDown ?? this.coolingDown,
    showErrors: showErrors ?? this.showErrors,
    failure: failure == null ? this.failure : failure(),
    screenshotProblem: screenshotProblem == null
        ? this.screenshotProblem
        : screenshotProblem(),
    sent: sent ?? this.sent,
    isQueued: isQueued ?? this.isQueued,
  );
}

/// Writes one problem report. What was typed is kept when the form closes.
class BugReportCubit extends Cubit<BugReportState> {
  BugReportCubit({
    required this.repository,
    required this.diagnostics,
    required this.picker,
  }) : super(const BugReportState());

  final BugReportsRepository repository;
  final Diagnostics diagnostics;
  final ScreenshotPicker picker;
  final _cooldown = SubmitCooldown();

  /// Brings back the last draft, or starts one about the present problem.
  Future<void> load({String? errorCode}) async {
    final now = await diagnostics.snapshot(errorCode: errorCode);
    final draft = await repository.draft();
    if (isClosed) return;
    emit(state.copyWith(draft: draft ?? BugReportDraft.about(now)));
    // Held back while it is open here, or it could leave half corrected.
    if (draft != null && draft.isWaiting) {
      await repository.keep(draft.waiting(waiting: false));
    }
  }

  void setDescription(String text) => _edit((d) => d.edited(description: text));
  void setSteps(String text) => _edit((d) => d.edited(steps: text));
  void removeScreenshot() => _edit((d) => d.edited(screenshot: () => null));

  void _edit(BugReportDraft Function(BugReportDraft draft) change) {
    final draft = state.draft;
    if (draft == null || state.sending) return;
    emit(
      state.copyWith(
        draft: change(draft),
        failure: () => null,
        screenshotProblem: () => null,
      ),
    );
  }

  Future<void> addScreenshot({required bool fromCamera}) async {
    // Some phones close the app while its camera is open.
    await _keep();
    try {
      final screenshot = await picker.pick(fromCamera: fromCamera);
      if (isClosed || screenshot == null) return;
      _edit((d) => d.edited(screenshot: () => screenshot));
    } on ScreenshotProblem catch (problem) {
      if (isClosed) return;
      emit(state.copyWith(screenshotProblem: () => problem.message));
    }
  }

  Future<void> send() async {
    final draft = state.draft;
    if (draft == null || !state.canSend) return;
    if (draft.descriptionError != null) {
      return emit(state.copyWith(showErrors: true));
    }
    emit(state.copyWith(sending: true, failure: () => null));
    final result = await repository.send(draft);
    if (isClosed) return;
    await (result.isRight() ? repository.discardDraft() : _keep());
    if (isClosed) return;
    result.fold((failure) {
      _cooldown.onFailure(failure, () {
        if (!isClosed) emit(state.copyWith(coolingDown: false));
      });
      emit(
        state.copyWith(
          sending: false,
          coolingDown: _cooldown.active,
          failure: () => failure,
        ),
      );
    }, (sent) => emit(state.copyWith(sending: false, sent: sent)));
  }

  /// Leaves it on the phone, to go by itself when the connection is back.
  Future<void> sendLater() async {
    final draft = state.draft;
    if (draft == null || !state.canSendLater) return;
    await repository.keep(draft.waiting(waiting: true));
    if (!isClosed) emit(state.copyWith(isQueued: true));
  }

  Future<void> _keep() async {
    final draft = state.draft;
    if (draft != null && state.sent == null && !state.isQueued) {
      await repository.keep(draft);
    }
  }

  @override
  Future<void> close() async {
    _cooldown.cancel();
    await _keep();
    return super.close();
  }
}
