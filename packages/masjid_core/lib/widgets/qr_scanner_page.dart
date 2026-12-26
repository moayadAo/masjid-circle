import 'package:flutter/material.dart';
import 'package:masjid_core/design_app/app_toast/app_toast.dart';
import 'package:masjid_core/design_app/theme/app_colors.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Opens the camera. Null when the user went back without a code.
Future<String?> scanCode(BuildContext context, {required String title}) =>
    Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => QrScannerPage(title: title)),
    );

/// The camera on the whole screen. Closes with the first code it reads.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key, required this.title});

  final String title;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  void _handleScanResult(String? value) {
    if (_handled) return;

    final code = value?.trim();
    if (code == null || code.isEmpty) {
      if (mounted) {
        AppToast.warning(context, 'لم يتم قراءة أي رمز QR، حاول مرة أخرى');
      }
      return;
    }

    _handled = true;
    Navigator.pop(context, code);
  }

  void _onDetect(BarcodeCapture capture) {
    final barcode = capture.barcodes.firstOrNull;
    _handleScanResult(barcode?.rawValue);
  }

  void _onClosePressed() {
    if (_handled) return;

    _handled = true;
    Navigator.pop(context, null);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) {
        if (!_handled) {
          _handled = true;
          Navigator.pop(context, null);
        }
      },
      child: Scaffold(
        backgroundColor: context.colors.primary,
        appBar: AppBar(
          backgroundColor: context.colors.primary,
          foregroundColor: context.colors.onPrimary,
          leading: IconButton(
            onPressed: _onClosePressed,
            tooltip: 'رجوع',
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            widget.title,
            style: TextStyle(color: context.colors.onPrimary),
          ),
        ),
        body: MobileScanner(controller: _controller, onDetect: _onDetect),
      ),
    );
  }
}

extension on List<Barcode> {
  Barcode? get firstOrNull => isEmpty ? null : first;
}
