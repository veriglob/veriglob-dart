import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../verification/verification_request.dart';

/// A widget that displays a QR code for a verification request.
///
/// Verifiers use this widget to show a QR code that holders can scan
/// to present their credentials.
class VerificationQrDisplay extends StatefulWidget {
  /// The verification request to display.
  final VerificationRequest request;

  /// Size of the QR code.
  final double size;

  /// Background color of the QR code.
  final Color backgroundColor;

  /// Foreground color of the QR code.
  final Color foregroundColor;

  /// Whether to show the expiry countdown.
  final bool showExpiry;

  /// Whether to show the verifier name.
  final bool showVerifierName;

  /// Whether to show the requested claims.
  final bool showRequestedClaims;

  /// Callback when the request expires.
  final VoidCallback? onExpired;

  /// Custom header widget.
  final Widget? header;

  /// Custom footer widget.
  final Widget? footer;

  /// Padding around the content.
  final EdgeInsets padding;

  const VerificationQrDisplay({
    super.key,
    required this.request,
    this.size = 250,
    this.backgroundColor = Colors.white,
    this.foregroundColor = Colors.black,
    this.showExpiry = true,
    this.showVerifierName = true,
    this.showRequestedClaims = true,
    this.onExpired,
    this.header,
    this.footer,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  State<VerificationQrDisplay> createState() => _VerificationQrDisplayState();
}

class _VerificationQrDisplayState extends State<VerificationQrDisplay> {
  Timer? _expiryTimer;
  Duration _remainingTime = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateRemainingTime();
    _startExpiryTimer();
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  void _startExpiryTimer() {
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemainingTime();
      if (_remainingTime.isNegative || _remainingTime == Duration.zero) {
        _expiryTimer?.cancel();
        widget.onExpired?.call();
      }
    });
  }

  void _updateRemainingTime() {
    setState(() {
      _remainingTime = widget.request.expiresAt.difference(
        DateTime.now().toUtc(),
      );
    });
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative) return 'Expired';
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = widget.request.isExpired;

    return Padding(
      padding: widget.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.header != null) widget.header!,

          if (widget.showVerifierName) ...[
            Text(
              widget.request.verifierName,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Requesting Verification',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
          ],

          // QR Code
          Container(
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                QrImageView(
                  data: widget.request.toQrData(),
                  version: QrVersions.auto,
                  size: widget.size,
                  backgroundColor: widget.backgroundColor,
                  eyeStyle: QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: widget.foregroundColor,
                  ),
                  dataModuleStyle: QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: widget.foregroundColor,
                  ),
                ),
                if (isExpired)
                  Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.timer_off, size: 48, color: Colors.red[400]),
                        const SizedBox(height: 8),
                        Text(
                          'Request Expired',
                          style: TextStyle(
                            color: Colors.red[400],
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          if (widget.showExpiry && !isExpired) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 20,
                  color: _remainingTime.inMinutes < 2
                      ? Colors.orange
                      : Colors.grey[600],
                ),
                const SizedBox(width: 8),
                Text(
                  'Expires in ${_formatDuration(_remainingTime)}',
                  style: TextStyle(
                    color: _remainingTime.inMinutes < 2
                        ? Colors.orange
                        : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],

          if (widget.showRequestedClaims &&
              widget.request.claimDemands.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildRequestedClaims(context),
          ],

          if (widget.footer != null) ...[
            const SizedBox(height: 16),
            widget.footer!,
          ],
        ],
      ),
    );
  }

  Widget _buildRequestedClaims(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Requested Information',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.request.claimDemands.map((claim) {
              return Chip(
                label: Text(
                  _formatClaimKey(claim.claimKey),
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: claim.required
                    ? Colors.blue[50]
                    : Colors.grey[200],
                side: BorderSide(
                  color: claim.required ? Colors.blue[200]! : Colors.grey[300]!,
                ),
                avatar: claim.required
                    ? Icon(
                        Icons.check_circle,
                        size: 16,
                        color: Colors.blue[400],
                      )
                    : Icon(
                        Icons.circle_outlined,
                        size: 16,
                        color: Colors.grey[400],
                      ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  String _formatClaimKey(String key) {
    // Convert camelCase to Title Case
    return key
        .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match.group(1)}')
        .trim()
        .split(' ')
        .map(
          (word) => word.isNotEmpty
              ? '${word[0].toUpperCase()}${word.substring(1)}'
              : '',
        )
        .join(' ');
  }
}
