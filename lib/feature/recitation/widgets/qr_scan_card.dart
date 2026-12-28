import 'package:masjid_core/constant/export_theme_files.dart';

/// Opens the camera. It looks like what the camera will look for.
class QrScanCard extends StatelessWidget {
  const QrScanCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.card,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.md,
        ),
        child: Column(
          children: [
            CustomPaint(
              painter: _Viewfinder(context.colors.primary),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Icon(
                  Icons.qr_code_2_rounded,
                  size: 88,
                  color: context.colors.foreground,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'مسح رمز الطالب',
              style: AppTextStyle.title(
                context,
              ).copyWith(color: context.colors.primary),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Four corners, as the camera shows them.
class _Viewfinder extends CustomPainter {
  const _Viewfinder(this.color);

  final Color color;

  static const _arm = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final (x, dx) in [(0.0, _arm), (size.width, -_arm)]) {
      for (final (y, dy) in [(0.0, _arm), (size.height, -_arm)]) {
        canvas.drawPath(
          Path()
            ..moveTo(x + dx, y)
            ..lineTo(x, y)
            ..lineTo(x, y + dy),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Viewfinder old) => old.color != color;
}
