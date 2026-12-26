import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid/core/access/access_context.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/widgets/app_scope.dart';
import 'package:masjid/routing/routes.dart';
import 'package:masjid_core/design_app/screen_util_ext/screen_util_ext.dart';
import 'package:masjid_core/design_app/theme/app_theme.dart';
import 'package:masjid_core/error/failure.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/states/empty_view.dart';
import 'package:masjid_core/widgets/states/error_view.dart';

import '../../support/harness.dart';

void main() {
  final cases = <(Failure, IconData, String, bool)>[
    (
      const OfflineFailure(),
      Icons.cloud_off_outlined,
      'لا يوجد اتصال بالإنترنت',
      true,
    ),
    (
      const TimeoutFailure(),
      Icons.wifi_tethering_error_rounded,
      'الاتصال ضعيف',
      true,
    ),
    (
      const ForbiddenFailure(),
      Icons.lock_outline_rounded,
      'هذه الصفحة غير متاحة لك',
      false,
    ),
    (
      const NotFoundFailure('الطالب غير موجود'),
      Icons.search_off_rounded,
      'الطالب غير موجود',
      false,
    ),
    (
      const SessionExpiredFailure(),
      Icons.logout_rounded,
      'انتهت الجلسة. سجّل الدخول مرة أخرى.',
      false,
    ),
    (
      RateLimitedFailure(null, 30),
      Icons.hourglass_empty_rounded,
      'محاولات كثيرة. انتظر 30 ثانية ثم أعد المحاولة.',
      true,
    ),
    (
      const ConflictFailure('الدورة مغلقة'),
      Icons.info_outline_rounded,
      'الدورة مغلقة',
      true,
    ),
    (
      const ServerFailure(),
      Icons.error_outline_rounded,
      'تعذّر عرض البيانات',
      true,
    ),
  ];

  for (final (failure, icon, title, canRetry) in cases) {
    testWidgets('T1: ${failure.runtimeType} has its own words and icon', (
      tester,
    ) async {
      var retries = 0;
      await pumpScreen(
        tester,
        ErrorView(failure: failure, onRetry: () => retries++),
      );
      expect(find.byIcon(icon), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      final retry = find.text('إعادة المحاولة');
      expect(retry, canRetry ? findsOneWidget : findsNothing);
      if (canRetry) await tester.tap(retry);
      expect(retries, canRetry ? 1 : 0);
    });
  }

  testWidgets('a broken server can be reported from the error itself', (
    tester,
  ) async {
    await getIt.reset();
    useFakeSession();
    await signIn(
      const AccessContext(abilities: {'can_report_bugs': true}, cycleId: 2),
    );
    Object? code;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: ErrorView(
              failure: const ServerFailure(null, 'boom'),
              onRetry: () {},
            ),
          ),
        ),
        GoRoute(
          path: Routes.newBugReport,
          builder: (_, state) {
            code = state.extra;
            return const Text('report');
          },
        ),
      ],
    );
    await tester.pumpWidget(
      ScreenUtilBootstrap.init(
        builder: (_, _) => MaterialApp.router(
          builder: (_, child) => AppScope(child: child!),
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('إبلاغ عن المشكلة'));
    await tester.pumpAndSettle();
    expect(find.text('report'), findsOneWidget);
    expect(code, 'boom');
  });

  testWidgets('an empty screen offers the way out of it', (tester) async {
    var pressed = false;
    await pumpScreen(
      tester,
      EmptyView(
        title: 'لا توجد جلسات',
        action: AppButton(label: 'إضافة', onPressed: () => pressed = true),
      ),
    );
    await tester.tap(find.text('إضافة'));
    expect(pressed, isTrue);
  });

  testWidgets('a button that is working cannot be pressed again', (
    tester,
  ) async {
    var presses = 0;
    for (final loading in [false, true]) {
      await pumpScreen(
        tester,
        AppButton(label: 'حفظ', loading: loading, onPressed: () => presses++),
      );
      await tester.tap(find.text('حفظ'));
      expect(
        tester.getSize(find.byType(AppButton)).height,
        greaterThanOrEqualTo(48),
      );
    }
    expect(presses, 1);
  });
}
