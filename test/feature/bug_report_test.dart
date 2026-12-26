import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/design_app/theme/app_theme.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/diagnostics/diagnostics.dart';
import 'package:masjid/core/error/failure.dart';
import 'package:masjid/core/widgets/failure_toast.dart';
import 'package:masjid/feature/bug_report/data/bug_reports_repository.dart';
import 'package:masjid/feature/bug_report/data/model/bug_report_draft.dart';
import 'package:masjid/feature/bug_report/data/model/screenshot.dart';
import 'package:masjid/feature/bug_report/data/model/sent_bug_report.dart';
import 'package:masjid/feature/bug_report/data/screenshot_picker.dart';
import 'package:masjid/feature/bug_report/presentation/cubit/bug_report_cubit.dart';
import 'package:masjid/feature/bug_report/presentation/pages/bug_report_page.dart';
import 'package:masjid/feature/bug_report/presentation/pages/bug_reports_page.dart';
import 'package:masjid/routing/route_access.dart';
import 'package:masjid/routing/routes.dart';

import '../support/harness.dart';
import '../support/offline.dart';

/// The smallest real picture.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

const _description = 'عند حفظ الحضور يعود التطبيق إلى الرئيسية';

final _access = AccessContext(
  abilities: {...teacherAccess.abilities, 'can_report_bugs': true},
  features: teacherAccess.features,
  circlesCount: 1,
  cycleId: 2,
);

class _FakePicker implements ScreenshotPicker {
  Object? result;

  @override
  Future<Screenshot?> pick({required bool fromCamera}) async {
    if (result case final ScreenshotProblem problem) throw problem;
    return result as Screenshot?;
  }
}

void main() {
  late FakePhone phone;
  late _FakePicker picker;
  late FutureOr<ResponseBody> Function(RequestOptions) answer;

  ResponseBody sent(RequestOptions _) =>
      FakeServer.json(201, fixture('bug_report_sent'));

  setUp(() async {
    await getIt.reset();
    useFakeSession();
    await signIn(_access);
    phone = FakePhone()..install();
    picker = _FakePicker();
    getIt.registerSingleton<ScreenshotPicker>(picker);
    answer = sent;
    phone.answer = (request) async => request.path.endsWith('/bug-reports')
        ? answer(request)
        : FakePhone.applyAll(request);
  });

  BugReportsRepository repository() => getIt<BugReportsRepository>();
  BugReportCubit open() => BugReportCubit(
    repository: repository(),
    diagnostics: phone.diagnostics,
    picker: picker,
  );
  List<RequestOptions> posts() => [
    for (final r in phone.net.server.requests)
      if (r.path.endsWith('/bug-reports') && r.method == 'POST') r,
  ];
  Map<String, String> fields(RequestOptions request) =>
      Map.fromEntries((request.data as FormData).fields);
  Object? key(RequestOptions request) => request.headers['Idempotency-Key'];

  group('what is known about a problem', () {
    test('the code and address of the last failure, without the query', () {
      final about = Diagnostics(readDevice: phone.diagnostics.readDevice)
        ..onScreen(Routes.circleDetails, {'circleId': '7'})
        ..onFailure('api/mobile/v1/students?code=STU-1', const ServerFailure());
      return about.snapshot().then((context) {
        expect(context.requestPath, 'api/mobile/v1/students');
        expect(context.screen, '/my-circles/:circleId');
        expect(context.circleId, 7);
        expect(context.deviceModel, 'Samsung A15');
        expect(ProblemContext.fromJson(context.toJson()).toJson(), {
          ...context.toJson(),
        });
      });
    });

    test('every kind of failure has a code', () async {
      final about = phone.diagnostics;
      for (final (failure, status, code) in [
        (const OfflineFailure(), null, 'offline'),
        (const TimeoutFailure(), null, 'timeout'),
        (const ServerFailure(), 500, 'http_500'),
        (const ConflictFailure('', errorCode: 'taken'), 409, 'taken'),
      ]) {
        about.onFailure('p', failure, status: status);
        expect((await about.snapshot()).errorCode, code);
      }
      final chosen = await about.snapshot(errorCode: 'unreadable_answer');
      expect(chosen.errorCode, 'unreadable_answer');
    });

    test('a failed request is remembered by itself', () async {
      phone.answer = (_) async => FakeServer.error(500, 'x');
      await repository().mine(page: 1);
      final about = await phone.diagnostics.snapshot();
      expect(about.errorCode, 'http_500');
      expect(about.requestPath, endsWith('/bug-reports'));
    });

    test('a picture is known by its content', () {
      Uint8List bytes(List<int> b) => Uint8List.fromList(b);
      expect(Screenshot.of(_png)?.mimeType, 'image/png');
      expect(Screenshot.of(bytes([0xFF, 0xD8, 0xFF, 1]))?.type, 'jpeg');
      expect(Screenshot.of(bytes([...'RIFF1234WEBP'.codeUnits]))?.type, 'webp');
      expect(Screenshot.of(bytes([...'GIF89a'.codeUnits])), isNull);
      expect(Screenshot.of(bytes([])), isNull);
    });

    test('states have Arabic labels, also one added later', () {
      expect(
        {for (final s in BugReportStatus.values) s.code: s.label},
        {
          'new': 'جديد',
          'in_review': 'قيد المراجعة',
          'forwarded': 'تم تحويله',
          'duplicate': 'مكرر',
          'closed': 'مغلق',
          '': 'غير معروف',
        },
      );
      final later = SentBugReport.fromJson(const {
        'reference': 'BR-2',
        'status': 'fixed',
        'status_label': 'تم إصلاحه',
      });
      expect(later.status, BugReportStatus.unknown);
      expect(later.statusLabel, 'تم إصلاحه');
    });

    test('only someone who may report opens the screens', () {
      for (final route in [Routes.bugReports, Routes.newBugReport]) {
        expect(RouteAccess.allows(route, _access), isTrue);
        expect(RouteAccess.allows(route, teacherAccess), isFalse);
      }
    });
  });

  group('sending', () {
    tearDown(() => phone.dispose());

    test('a short description is refused here, not by the server', () async {
      final cubit = open();
      await cubit.load();
      cubit.setDescription('  لا يعمل   ');
      await cubit.send();
      expect(cubit.state.errors.keys, ['description']);
      expect(posts(), isEmpty);
      cubit.setDescription(_description);
      expect(cubit.state.errors, isEmpty);
      await cubit.close();
    });

    test('everything the server needs is in the form', () async {
      phone.diagnostics
        ..onScreen(Routes.circleDetails, {'circleId': '1'})
        ..onFailure('api/x', const ServerFailure(), status: 500);
      picker.result = Screenshot.of(_png);
      final cubit = open();
      await cubit.load();
      cubit
        ..setDescription(' $_description ')
        ..setSteps('1. حفظت');
      await cubit.addScreenshot(fromCamera: false);
      await cubit.send();

      expect(cubit.state.sent?.reference, 'BR-1');
      expect(fields(posts().single), {
        'description': _description,
        'steps': '1. حفظت',
        'screen': '/my-circles/:circleId',
        'app_version': 'unknown',
        'platform': 'android',
        'os_version': 'Android 14 (SDK 34)',
        'device_model': 'Samsung A15',
        'last_error_code': 'http_500',
        'last_request_path': 'api/x',
        'circle_id': '1',
      });
      final file = (posts().single.data as FormData).files.single;
      expect(file.key, 'screenshot');
      expect(file.value.filename, 'screenshot.png');
      expect('${file.value.contentType}', 'image/png');
      expect(file.value.length, _png.length);
      await cubit.close();
      expect(await repository().draft(), isNull);
    });

    test('a lost answer is asked for again under the same key', () async {
      var attempts = 0;
      answer = (request) => ++attempts == 1
          ? throw DioException.receiveTimeout(
              timeout: Duration.zero,
              requestOptions: request,
            )
          : sent(request);
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.send();
      expect(cubit.state.failure, isA<TimeoutFailure>());
      await cubit.send();
      expect(cubit.state.sent, isNotNull);
      expect(posts().map(key).toSet(), hasLength(1));
      await cubit.close();
    });

    test('a changed report is not taken for the first one', () async {
      phone.offline = true;
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.send();
      phone.offline = false;
      cubit.setSteps('خطوات');
      await cubit.send();
      expect(posts().map(key).toSet(), hasLength(2));
      await cubit.close();
    });

    test('a picture can be sent again while the server is busy', () async {
      var attempts = 0;
      answer = (request) => ++attempts == 1
          ? FakeServer.error(409, 'x', code: 'request_in_progress')
          : sent(request);
      picker.result = Screenshot.of(_png);
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.addScreenshot(fromCamera: true);
      await cubit.send();
      expect(cubit.state.sent, isNotNull);
      expect(posts(), hasLength(2));
      await cubit.close();
    });

    test('a circle the server does not know does not stop it', () async {
      phone.diagnostics.onScreen(Routes.circleDetails, {'circleId': '9'});
      answer = (request) => fields(request).containsKey('circle_id')
          ? FakeServer.json(422, fixture('bug_report_circle_invalid'))
          : sent(request);
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.send();
      expect(cubit.state.sent, isNotNull);
      await cubit.close();
    });

    test('pressing twice sends once', () async {
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await Future.wait([cubit.send(), cubit.send()]);
      expect(posts(), hasLength(1));
      await cubit.close();
    });

    test('too many reports: the button waits', () async {
      answer = (_) => FakeServer.error(
        429,
        'x',
        code: 'too_many_requests',
        data: {'retry_after': 3600},
      );
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.send();
      expect(cubit.state.canSend, isFalse);
      expect(cubit.state.draft?.description, _description);
      await cubit.close();
    });

    test('a picture that cannot be used says why', () async {
      picker.result = const ScreenshotProblem('السبب');
      final cubit = open();
      await cubit.load();
      await cubit.addScreenshot(fromCamera: false);
      expect(cubit.state.errors, {'screenshot': 'السبب'});
      expect(cubit.state.draft?.screenshot, isNull);
      await cubit.close();
    });
  });

  group('the draft', () {
    tearDown(() => phone.dispose());

    test('is there when the form is opened again, picture included', () async {
      phone.offline = true;
      picker.result = Screenshot.of(_png);
      var cubit = open();
      await cubit.load();
      cubit
        ..setDescription(_description)
        ..setSteps('خطوات');
      await cubit.addScreenshot(fromCamera: false);
      await cubit.send();
      expect(cubit.state.failure, isA<OfflineFailure>());
      expect(cubit.state.draft?.description, _description);
      await cubit.close();

      cubit = open();
      await cubit.load();
      expect(cubit.state.draft?.description, _description);
      expect(cubit.state.draft?.steps, 'خطوات');
      expect(cubit.state.draft?.screenshot?.bytes, _png);
      cubit.removeScreenshot();
      await cubit.close();
      expect((await repository().draft())?.screenshot, isNull);
    });

    test('an empty one is not kept', () async {
      final cubit = open();
      await cubit.load();
      cubit
        ..setDescription('كلام')
        ..setDescription(' ');
      await cubit.close();
      expect(await repository().draft(), isNull);
    });

    test('one kept by closing does not go out by itself', () async {
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.close();
      expect(await repository().sendWaiting(), isNull);
      expect(posts(), isEmpty);
    });

    Future<void> leaveWaiting() async {
      phone.offline = true;
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.sendLater();
      expect(cubit.state.isQueued, isFalse, reason: 'nothing failed yet');
      await cubit.send();
      await cubit.sendLater();
      expect(cubit.state.isQueued, isTrue);
      await cubit.close();
      phone.offline = false;
    }

    test('one that waits is sent once, and then gone', () async {
      await leaveWaiting();
      final results = await Future.wait([
        repository().sendWaiting(),
        repository().sendWaiting(),
      ]);
      expect(results.map((r) => r?.reference), ['BR-1', 'BR-1']);
      expect(posts().map(key).toSet(), hasLength(1));
      expect(await repository().draft(), isNull);
      expect(await repository().sendWaiting(), isNull);
    });

    test('one that waits stays while the server cannot take it', () async {
      await leaveWaiting();
      answer = (_) => FakeServer.error(500, 'x');
      expect(await repository().sendWaiting(), isNull);
      expect((await repository().draft())?.isWaiting, isTrue);
    });

    test('a refused one is not sent again and again', () async {
      await leaveWaiting();
      answer = (_) => FakeServer.error(422, 'x', code: 'validation_failed');
      await repository().sendWaiting();
      final draft = await repository().draft();
      expect(draft?.isWaiting, isFalse);
      expect(draft?.description, _description);
    });

    test('one that waits is held back while it is being changed', () async {
      await leaveWaiting();
      final cubit = open();
      await cubit.load();
      expect(await repository().sendWaiting(), isNull);
      cubit.setSteps('خطوات');
      await cubit.close();
      expect((await repository().draft())?.isWaiting, isTrue);
    });

    test('belongs to its writer only', () async {
      final cubit = open();
      await cubit.load();
      cubit.setDescription(_description);
      await cubit.close();
      phone.userId = 3;
      expect(await repository().draft(), isNull);
    });
  });

  group('screens', () {
    Future<void> show(WidgetTester tester, Widget page) async {
      await pumpScreen(tester, page);
      await settle(tester);
    }

    Future<void> stop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      await during(tester, phone.dispose);
      await tester.pump();
    }

    Future<void> press(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pump();
      await tester.tap(find.text(text));
      await settle(tester);
    }

    testWidgets('writing, sending, and copying the number', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await show(tester, const BugReportPage());
      await press(tester, 'إرسال البلاغ');
      expect(find.textContaining('10 أحرف على الأقل'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, _description);
      await press(tester, 'إرسال البلاغ');
      expect(find.textContaining('تم استلام بلاغك برقم'), findsOneWidget);
      await press(tester, 'نسخ رقم البلاغ');
      expect(copied, 'BR-1');
      await stop(tester);
    });

    testWidgets('what is sent by itself can be read first', (tester) async {
      await show(tester, const BugReportPage(errorCode: 'unreadable_answer'));
      expect(find.textContaining('Samsung A15'), findsNothing);
      await press(tester, 'معلومات تُرسل تلقائيًا');
      expect(find.textContaining('Samsung A15'), findsOneWidget);
      expect(find.textContaining('unreadable_answer'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('without a connection it can be left for later', (
      tester,
    ) async {
      phone.offline = true;
      await show(tester, const BugReportPage());
      expect(find.text('إرسال لاحقًا'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, _description);
      await press(tester, 'إرسال البلاغ');
      expect(find.text('إرسال لاحقًا'), findsOneWidget);
      expect(find.text(_description), findsOneWidget);
      await stop(tester);
    });

    testWidgets('large text does not break the form', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      picker.result = Screenshot.of(_png);
      await show(tester, const BugReportPage());
      await press(tester, 'من الصور');
      expect(find.text('إزالة الصورة'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await stop(tester);
    });

    testWidgets('my reports: the number, the state, and the unsent one', (
      tester,
    ) async {
      answer = (_) => FakeServer.json(200, fixture('bug_reports'));
      final about = await phone.diagnostics.snapshot();
      await during(
        tester,
        () => repository().keep(
          BugReportDraft.about(about).edited(description: _description),
        ),
      );
      await show(tester, const BugReportsPage());
      expect(find.textContaining('BR-1'), findsOneWidget);
      expect(find.text('جديد'), findsOneWidget);
      expect(find.text('لديك بلاغ لم يُرسل.'), findsOneWidget);
      await stop(tester);
    });

    testWidgets('no reports yet', (tester) async {
      final none = fixture('bug_reports')..['data'] = <Object>[];
      answer = (_) => FakeServer.json(200, none);
      await show(tester, const BugReportsPage());
      expect(find.text('لم ترسل أي بلاغ بعد'), findsOneWidget);
      await stop(tester);
    });

    group('an error offers a report', () {
      Future<Object?> tapReport(WidgetTester tester, Failure failure) async {
        Object? opened;
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => TextButton(
                onPressed: () => showFailure(context, failure),
                child: const Text('حفظ'),
              ),
            ),
            GoRoute(
              path: Routes.newBugReport,
              builder: (_, state) {
                opened = state.extra;
                return const SizedBox();
              },
            ),
          ],
        );
        await pumpScreen(
          tester,
          MaterialApp.router(theme: AppTheme.light, routerConfig: router),
        );
        await tester.tap(find.text('حفظ'));
        await tester.pump();
        expect(find.text(failure.message), findsOneWidget);
        if (find.text('إبلاغ').evaluate().isNotEmpty) {
          await tester.tap(find.text('إبلاغ'));
          await settle(tester);
          expect(find.text(failure.message), findsNothing);
        }
        await stop(tester);
        return opened;
      }

      testWidgets('when the server broke, with its code', (tester) async {
        const failure = ServerFailure(null, 'server_error');
        expect(await tapReport(tester, failure), 'server_error');
      });

      testWidgets('but not when the user may not do it', (tester) async {
        expect(await tapReport(tester, const ForbiddenFailure()), isNull);
      });

      testWidgets('nor to someone who may not report', (tester) async {
        await during(tester, signIn);
        const failure = ServerFailure(null, 'server_error');
        expect(await tapReport(tester, failure), isNull);
      });
    });
  });
}
