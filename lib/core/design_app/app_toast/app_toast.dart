import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:masjid/core/design_app/typography/style_app.dart';

// ─── Toast Types ──────────────────────────────────────────────────────────────

enum AppToastType { success, error, warning, info }

/// A button beside the message.
typedef ToastAction = ({String label, VoidCallback onPressed});

// ─── AppToast ─────────────────────────────────────────────────────────────────

class AppToast {
  AppToast._();
  static OverlayEntry? _currentEntry;
  // ── Public API ───────────────────────────────────────────────────────────────

  static void success(BuildContext context, String message) =>
      _show(context, message, AppToastType.success);

  static void error(
    BuildContext context,
    String message, {
    ToastAction? action,
  }) =>
      _showOn(Overlay.of(context), message, AppToastType.error, action: action);

  static void warning(BuildContext context, String message) =>
      _show(context, message, AppToastType.warning);

  static void info(
    BuildContext context,
    String message, {
    ToastAction? action,
  }) => infoOn(Overlay.of(context), message, action: action);

  /// For code that has no screen context, like the session coordinator.
  static void warningOn(OverlayState overlay, String message) =>
      _showOn(overlay, message, AppToastType.warning);

  static void infoOn(
    OverlayState overlay,
    String message, {
    ToastAction? action,
  }) => _showOn(overlay, message, AppToastType.info, action: action);

  static void successOn(OverlayState overlay, String message) =>
      _showOn(overlay, message, AppToastType.success);

  // ── Core ──────────────────────────────────────────────────────────────────────

  static void _show(BuildContext context, String message, AppToastType type) =>
      _showOn(Overlay.of(context), message, type);

  static void _showOn(
    OverlayState overlay,
    String message,
    AppToastType type, {
    ToastAction? action,
  }) {
    // إزالة التنبيه السابق إن وجد
    _currentEntry?.remove();

    late final OverlayEntry entry;
    void close() {
      // A newer toast may have replaced this one already.
      if (_currentEntry != entry) return;
      entry.remove();
      _currentEntry = null;
    }

    entry = _currentEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 50.h, // سيظهر من الأعلى ليكون مرئياً فوق الـ Bottom Sheet
        left: 20.w,
        right: 20.w,
        child: Material(
          color: Colors.transparent,
          child: _ToastContent(
            message: message,
            type: type,
            action: action == null
                ? null
                : (
                    label: action.label,
                    onPressed: () {
                      close();
                      action.onPressed();
                    },
                  ),
          ),
        ),
      ),
    );

    // استخدام Overlay.of(context) لضمان الظهور فوق الـ Modal
    overlay.insert(entry);

    // Time to read it, and to reach for the button.
    Future.delayed(Duration(seconds: action == null ? 3 : 6), close);
  }
}

// ─── Toast Content Widget ─────────────────────────────────────────────────────

class _ToastContent extends StatelessWidget {
  final String message;
  final AppToastType type;

  final ToastAction? action;

  const _ToastContent({required this.message, required this.type, this.action});

  // ── Config per type ───────────────────────────────────────────────────────────

  Color get _backgroundColor {
    return switch (type) {
      AppToastType.success => const Color(0xFF2ECC71),
      AppToastType.error => const Color(0xFFE74C3C),
      AppToastType.warning => const Color(0xFFF39C12),
      AppToastType.info => const Color(0xFF2980B9),
    };
  }

  IconData get _icon {
    return switch (type) {
      AppToastType.success => Icons.check_circle_outline_rounded,
      AppToastType.error => Icons.cancel_outlined,
      AppToastType.warning => Icons.warning_amber_rounded,
      AppToastType.info => Icons.info_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: _backgroundColor.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // النص
          Flexible(
            child: Text(
              message,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.bodyMd(context).copyWith(color: Colors.white),
            ),
          ),

          SizedBox(width: 10.w),

          if (action case final action?)
            TextButton(
              onPressed: action.onPressed,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
              ),
              child: Text(action.label),
            ),

          // الأيقونة
          Icon(_icon, color: Colors.white, size: 22.sp),
        ],
      ),
    );
  }
}
