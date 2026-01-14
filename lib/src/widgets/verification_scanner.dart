import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../verification/verification_request.dart';

/// A widget that scans QR codes for verification requests.
///
/// Holders use this widget to scan a verifier's QR code and
/// present their credentials.
class VerificationScanner extends StatefulWidget {
  /// Callback when a verification request is successfully scanned.
  final void Function(VerificationRequest request) onRequestScanned;

  /// Callback when an error occurs during scanning.
  final void Function(String error)? onError;

  /// Whether to show the scan overlay.
  final bool showOverlay;

  /// Color of the scan overlay border.
  final Color overlayColor;

  /// Custom overlay widget.
  final Widget? customOverlay;

  /// Whether to automatically close after a successful scan.
  final bool autoClose;

  /// Title shown at the top of the scanner.
  final String? title;

  /// Instructions shown below the scanner.
  final String? instructions;

  const VerificationScanner({
    super.key,
    required this.onRequestScanned,
    this.onError,
    this.showOverlay = true,
    this.overlayColor = Colors.blue,
    this.customOverlay,
    this.autoClose = false,
    this.title,
    this.instructions,
  });

  @override
  State<VerificationScanner> createState() => _VerificationScannerState();
}

class _VerificationScannerState extends State<VerificationScanner> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _hasScanned = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first;
    final rawValue = barcode.rawValue;

    if (rawValue == null || rawValue.isEmpty) return;

    try {
      final request = VerificationRequest.fromQrData(rawValue);

      if (request.isExpired) {
        widget.onError?.call('This verification request has expired');
        return;
      }

      setState(() => _hasScanned = true);
      widget.onRequestScanned(request);

      if (widget.autoClose && mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      widget.onError?.call('Invalid QR code format');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          MobileScanner(controller: _controller, onDetect: _onDetect),

          // Overlay
          if (widget.showOverlay)
            widget.customOverlay ?? _buildDefaultOverlay(context),

          // Title and instructions
          SafeArea(
            child: Column(
              children: [
                if (widget.title != null) ...[
                  const SizedBox(height: 40),
                  Text(
                    widget.title!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
                const Spacer(),
                if (widget.instructions != null) ...[
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      widget.instructions!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .8),
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),

          // Close button
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),

          // Flash and camera switch controls
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 100),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildControlButton(
                      icon: Icons.flash_on,
                      onPressed: () => _controller.toggleTorch(),
                    ),
                    const SizedBox(width: 24),
                    _buildControlButton(
                      icon: Icons.cameraswitch,
                      onPressed: () => _controller.switchCamera(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultOverlay(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scanAreaSize = size.width * 0.7;

    return Stack(
      children: [
        // Darkened areas
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: .6),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
              ),
              Center(
                child: Container(
                  width: scanAreaSize,
                  height: scanAreaSize,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Scan area border
        Center(
          child: Container(
            width: scanAreaSize,
            height: scanAreaSize,
            decoration: BoxDecoration(
              border: Border.all(color: widget.overlayColor, width: 3),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              children: [
                // Corner accents
                ..._buildCornerAccents(scanAreaSize),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCornerAccents(double size) {
    const cornerSize = 30.0;
    const strokeWidth = 4.0;

    return [
      // Top-left
      Positioned(
        top: -2,
        left: -2,
        child: _buildCorner(cornerSize, strokeWidth, 0),
      ),
      // Top-right
      Positioned(
        top: -2,
        right: -2,
        child: _buildCorner(cornerSize, strokeWidth, 1),
      ),
      // Bottom-left
      Positioned(
        bottom: -2,
        left: -2,
        child: _buildCorner(cornerSize, strokeWidth, 3),
      ),
      // Bottom-right
      Positioned(
        bottom: -2,
        right: -2,
        child: _buildCorner(cornerSize, strokeWidth, 2),
      ),
    ];
  }

  Widget _buildCorner(double size, double strokeWidth, int rotation) {
    return Transform.rotate(
      angle: rotation * 1.5708, // 90 degrees in radians
      child: CustomPaint(
        size: Size(size, size),
        painter: _CornerPainter(
          color: widget.overlayColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _CornerPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
