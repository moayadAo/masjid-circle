// attendance_share_button.dart

import 'package:masjid/feature/attendance/data/attendance_models.dart';
import 'package:masjid/feature/attendance/widgets/attendance_share/attendance_share_controller.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';

class AttendanceShareButton extends StatefulWidget {
  final AttendanceSessionModel session;

  const AttendanceShareButton({super.key, required this.session});

  @override
  State<AttendanceShareButton> createState() => _AttendanceShareButtonState();
}

class _AttendanceShareButtonState extends State<AttendanceShareButton> {
  bool _isSharing = false;

  Future<void> _handleShare({required bool includeText}) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    final success = await AttendanceShareController.captureAndShare(
      context: context,
      session: widget.session,
      includeStudentDetails: includeText,
    );

    if (!mounted) return;
    setState(() => _isSharing = false);

    if (!success) {
      AppToast.error(context, 'تعذرت مشاركة سجل الحضور، حاول مرة أخرى');
    }
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'اختر طريقة المشاركة',
              style: AppTextStyle.headlineMd(
                context,
              ).copyWith(color: context.colors.foreground),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            _ShareOptionButton(
              icon: Icons.image_outlined,
              title: 'جدول فقط',
              description: 'مشاركة صورة الجدول فقط',
              onTap: () {
                Navigator.pop(context);
                _handleShare(includeText: false);
              },
            ),
            const SizedBox(height: 12),
            _ShareOptionButton(
              icon: Icons.info_outline,
              title: 'جدول مع التفاصيل',
              description: 'مشاركة الجدول مع أسماء الطلاب والحالة',
              onTap: () {
                Navigator.pop(context);
                _handleShare(includeText: true);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'مشاركة الحضور',
      onPressed: _isSharing ? null : _showShareOptions,
      icon: _isSharing
          ? const LoadingIndicator(width: 20, height: 20)
          : const Icon(Icons.ios_share_rounded),
    );
  }
}

class _ShareOptionButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _ShareOptionButton({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            border: Border.all(color: context.colors.border, width: 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: context.colors.primary, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyle.labelLg(
                        context,
                        context.colors.foreground,
                        null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: AppTextStyle.bodyMd(
                        context,
                      ).copyWith(color: context.colors.mutedForeground),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
