import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/format/arabic_format.dart';
import 'package:masjid_core/widgets/app_group.dart';
import 'package:url_launcher/url_launcher.dart';

/// A phone row with a call button.
class PhoneRow extends StatelessWidget {
  final String label;
  final String phone;

  const PhoneRow({super.key, required this.label, required this.phone});

  Future<void> _makePhoneCall(BuildContext context, String phone) async {
    // 1. Sanitization: Remove everything except numbers and '+'
    final String cleanedPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');

    final Uri launchUri = Uri(scheme: 'tel', path: cleanedPhone);

    // 2. Safety: Check if the device can handle the URL
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      // 3. Fallback: Notify the user if the action cannot be performed
      if (context.mounted) {
        AppToast.error(context, 'لا يمكن فتح تطبيق الاتصال على هذا الجهاز.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => AppRow(
    title: label,
    lines: [ltr(phone)],
    trailing: IconButton.filledTonal(
      tooltip: 'اتصال: $label',
      onPressed: () => _makePhoneCall(context, phone),
      icon: Icon(Icons.call_rounded, color: context.colors.primary),
    ),
  );
}
