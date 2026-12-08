import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/enums.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/section_header.dart';

/// Online QR scanner (FR-TKT-05..11, UC-05, IF-HW-01).
/// Camera permission is requested before scanning. Verification is
/// server-side; offline scans show a connection error and record nothing.
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  bool _processing = false;
  VerificationOutcome? _lastOutcome;
  String? _lastCode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() {
      _processing = true;
      _lastCode = code;
    });

    final online = await ConnectivityService(Connectivity()).isOnline;
    VerificationOutcome outcome;
    if (!online) {
      outcome = VerificationOutcome.offline;
    } else {
      try {
        outcome = await ref.read(ticketRepositoryProvider).verifyTicket(
              ticketCode: code,
              eventId: widget.eventId,
            );
      } catch (_) {
        outcome = VerificationOutcome.unknown;
      }
    }

    if (mounted) {
      setState(() {
        _lastOutcome = outcome;
        _processing = false;
      });
    }
  }

  void _reset() {
    setState(() {
      _lastOutcome = null;
      _lastCode = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final outcome = _lastOutcome;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan ticket')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                ),
                Positioned.fill(
                  child: Center(
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 3),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusXl,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_processing)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Color(0x66000000),
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (outcome != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.lg),
              decoration: BoxDecoration(
                color: _outcomeColor(outcome),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.radiusXl),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        _outcomeIcon(outcome),
                        color: Colors.white,
                        size: 28,
                      ),
                      const HSpace(AppDimensions.md),
                      Expanded(
                        child: Text(
                          outcome.message,
                          style: AppTextStyles.title.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_lastCode != null) ...[
                    const VSpace(AppDimensions.sm),
                    Text(
                      'Code: $_lastCode',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                  const VSpace(AppDimensions.md),
                  AppButton(
                    label: 'Scan next ticket',
                    variant: AppButtonVariant.secondary,
                    onPressed: _reset,
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Text(
                'Point the camera at an attendee QR ticket. '
                'Internet is required for verification.',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Color _outcomeColor(VerificationOutcome outcome) {
    return switch (outcome) {
      VerificationOutcome.success => AppColors.success,
      VerificationOutcome.alreadyUsed => AppColors.warning,
      VerificationOutcome.offline => AppColors.error,
      _ => AppColors.error,
    };
  }

  IconData _outcomeIcon(VerificationOutcome outcome) {
    return switch (outcome) {
      VerificationOutcome.success => Icons.check_circle_rounded,
      VerificationOutcome.alreadyUsed => Icons.warning_rounded,
      VerificationOutcome.offline => Icons.wifi_off_rounded,
      _ => Icons.error_rounded,
    };
  }
}
