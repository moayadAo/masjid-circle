import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid/core/constant/export_theme_files.dart';
import 'package:masjid/core/di/service_locator.dart';
import 'package:masjid/core/remote/remote_cubit.dart';
import 'package:masjid/feature/circle_reports/data/circle_reports_service.dart';
import 'package:masjid/feature/circle_reports/data/model/circle_report.dart';
import 'package:masjid/feature/circle_reports/data/model/report_period.dart';
import 'package:masjid/feature/circle_reports/presentation/pages/student_report_page.dart';
import 'package:masjid/feature/circle_reports/widgets/circle_report_sheet.dart';
import 'package:masjid/feature/circle_reports/widgets/circle_report_view.dart';
import 'package:masjid/feature/circle_reports/widgets/period_chips.dart';
import 'package:masjid/feature/circle_reports/widgets/remote_report.dart';
import 'package:masjid/feature/circle_reports/widgets/report_parts.dart';
import 'package:masjid/routing/app_router.dart';

class CircleReportsTab extends StatefulWidget {
  const CircleReportsTab({super.key, required this.circleId});

  final int circleId;

  @override
  State<CircleReportsTab> createState() => _CircleReportsTabState();
}

class _CircleReportsTabState extends State<CircleReportsTab>
    with AutomaticKeepAliveClientMixin {
  var _period = ReportPeriod.of(PeriodPreset.month, DateTime.now());

  /// The chosen period outlives a look at another tab.
  @override
  bool get wantKeepAlive => true;

  void _openStudent(StudentRow student) => context.push(
    Routes.studentReportPath(widget.circleId, student.id),
    extra: StudentReportArgs(name: student.name, period: _period),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final period = _period;
    return BlocProvider(
      // Another period is another report: no old numbers under a new name.
      key: ObjectKey(period),
      create: (_) => RemoteCubit<CircleReport>(
        () => getIt<CircleReportsService>().circle(widget.circleId, period),
      )..load(),
      child: RemoteReport<CircleReport>(
        header: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: PeriodChips(
            period: period,
            onChanged: (period) => setState(() => _period = period),
          ),
        ),
        builder: (context, report) => [
          Row(
            children: [
              Expanded(
                child: Text(
                  periodText(report.days),
                  style: AppTextStyle.bodyMd(
                    context,
                  ).copyWith(color: context.colors.mutedForeground),
                ),
              ),
              if (!report.isEmpty) _ShareButton(report: report),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (report.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                'لا توجد بيانات في هذه الفترة',
                textAlign: TextAlign.center,
                style: AppTextStyle.bodyMd(context),
              ),
            )
          else
            CircleReportView(report: report, onStudent: _openStudent),
        ],
      ),
    );
  }
}

class _ShareButton extends StatefulWidget {
  const _ShareButton({required this.report});

  final CircleReport report;

  @override
  State<_ShareButton> createState() => _ShareButtonState();
}

class _ShareButtonState extends State<_ShareButton> {
  var _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    var shared = false;
    try {
      shared = await shareCircleReport(context, widget.report);
    } on Exception {
      // No room on the phone, or no share sheet.
      shared = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!shared) AppToast.error(context, 'تعذرت مشاركة التقرير، حاول مجددًا');
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _busy ? null : _share,
    icon: const Icon(Icons.ios_share_rounded, size: AppIconSize.sm),
    label: Text(_busy ? 'جارٍ التجهيز' : 'مشاركة'),
  );
}
