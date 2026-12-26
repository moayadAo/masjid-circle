import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/notice_strip.dart';

/// What the shared widgets need to know about the app they are in. An app puts
/// one above its screens; without one the widgets do with less.
class CoreScope extends InheritedWidget {
  const CoreScope({
    super.key,
    this.reportAction = _noReport,
    this.offlineNotice = _plainNotice,
    required super.child,
  });

  /// Opens the form that reports a problem, or null where there is none.
  final VoidCallback? Function(BuildContext context, String? errorCode)
  reportAction;

  /// Says that a list may be out of date.
  final WidgetBuilder offlineNotice;

  static CoreScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CoreScope>() ??
      const CoreScope(child: SizedBox.shrink());

  static VoidCallback? _noReport(BuildContext context, String? errorCode) =>
      null;

  static Widget _plainNotice(BuildContext context) => const NoticeStrip(
    icon: Icons.cloud_off_outlined,
    text: 'أنت غير متصل بالإنترنت.',
  );

  @override
  bool updateShouldNotify(CoreScope oldWidget) =>
      reportAction != oldWidget.reportAction ||
      offlineNotice != oldWidget.offlineNotice;
}
