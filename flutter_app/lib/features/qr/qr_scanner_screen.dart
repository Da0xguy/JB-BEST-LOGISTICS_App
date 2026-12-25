import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/theme/app_theme.dart';
import '../../core/business.dart';

/// Returns the scanned tracking ID, or null if closed.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _controller = MobileScannerController(formats: [BarcodeFormat.qrCode]);
  bool _done = false;
  bool _unknown = false;

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final id = parseTrackingId(barcode.rawValue ?? '');
      if (id != null) {
        _done = true;
        HapticFeedback.mediumImpact();
        context.pop(id);
        return;
      }
    }
    if (!_unknown) setState(() => _unknown = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          systemOverlayStyle: AppTheme.lightStatusBar,
          titleTextStyle: AppText.display(18,
              color: Colors.white, weight: FontWeight.w600),
          title: const Text('Scan a label'),
          actions: [
            IconButton(
              tooltip: 'Toggle flashlight',
              onPressed: () => _controller.toggleTorch(),
              icon: const Icon(Icons.flashlight_on_outlined),
            ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.no_photography_outlined,
                          size: 48, color: Colors.white70),
                      const SizedBox(height: 16),
                      Text(
                        error.errorCode ==
                                MobileScannerErrorCode.permissionDenied
                            ? 'Allow camera access in your phone’s settings to scan labels.'
                            : 'The camera isn’t available. Go back and type the tracking number.',
                        textAlign: TextAlign.center,
                        style: AppText.body(15.5, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              overlayBuilder: (context, _) => Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 3),
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 32,
              right: 32,
              bottom: 56,
              child: SafeArea(
                child: Text(
                  _unknown
                      ? 'That code isn’t a JB & Best label. Try another.'
                      : 'Point at the QR code on the shipping label',
                  textAlign: TextAlign.center,
                  style: AppText.body(15,
                      color: Colors.white, weight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      );
}
