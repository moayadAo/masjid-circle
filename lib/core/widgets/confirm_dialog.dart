import 'package:masjid/core/constant/export_theme_files.dart';

/// Asks before something that cannot be taken back.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  required String no,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(title, style: AppTextStyle.headlineMd(context)),
          content: Text(message, style: AppTextStyle.bodyMd(context)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(no),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.danger,
              ),
              child: Text(yes),
            ),
          ],
        ),
      ),
    ) ??
    false;
