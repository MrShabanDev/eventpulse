import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/ticket_verification.dart';
import '../../providers/data_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ep/ep.dart';

/// Camera preview and online verification. A result must be dismissed before
/// another QR code is accepted, preventing repeated scans of the same ticket.
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key, required this.eventId});
  final String eventId;

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen>
    with WidgetsBindingObserver {
  // The scanner widget does not manage app lifecycle for an externally supplied
  // controller. Keep native start/stop/dispose operations serialized ourselves.
  late MobileScannerController _controller;
  late StreamSubscription<BarcodeCapture> _barcodes;
  Future<void> _cameraOperations = Future<void>.value();
  bool _disposed = false;
  bool _foreground = true;
  bool _cameraFault = false;
  bool _resetting = false;
  int _cameraGeneration = 0;
  int _sessionGeneration = 0;
  bool _ready = false;
  bool _processing = false;
  TicketVerification? _lastResult;
  String? _lastCode;

  MobileScannerController _newController() => MobileScannerController(
        // Starting and stopping are coordinated below, rather than by the
        // widget's automatic lifecycle behavior.
        autoStart: false,
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        formats: const [BarcodeFormat.qrCode],
      );

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _controller = _newController();
    _barcodes = _controller.barcodes.listen(_onDetect);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    unawaited(_syncCamera());
  }

  /// Apply the latest desired state *after* any earlier platform operation.
  /// This prevents a background/verification stop from racing a pending start.
  Future<void> _syncCamera() {
    _cameraOperations = _cameraOperations.then((_) async {
      if (_disposed || !mounted || _resetting) return;
      final shouldRun = _ready && _foreground && !_processing &&
          _lastResult == null && !_cameraFault &&
          ref.read(currentUserProvider) != null;
      try {
        if (shouldRun) {
          await _controller.start();
        } else {
          await _controller.stop();
        }
      } catch (_) {
        if (mounted && !_disposed) setState(() => _cameraFault = true);
      }
    });
    return _cameraOperations;
  }

  /// A permission-denied controller cannot start again in mobile_scanner 5.x.
  /// Recreate it only on an explicit retry, after the old platform view closes.
  void _retryCamera() {
    if (_resetting || _disposed) return;
    setState(() => _resetting = true);
    _cameraOperations = _cameraOperations.then((_) async {
      if (_disposed) return;
      try {
        // Cancellation prevents any further callbacks immediately; its future
        // is cleanup-only for the controller's broadcast stream.
        unawaited(_barcodes.cancel());
        await _controller.dispose();
        if (_disposed || !mounted) return;
        _controller = _newController();
        _barcodes = _controller.barcodes.listen(_onDetect);
        setState(() {
          _cameraGeneration++;
          _cameraFault = false;
          _resetting = false;
        });
      } catch (_) {
        if (mounted && !_disposed) {
          setState(() {
            _cameraFault = true;
            _resetting = false;
          });
        }
      }
    });
    unawaited(_syncCamera());
  }

  void _sessionChanged(String? previous, String? next) {
    if (previous == next) return;
    // Even a return to the same account represents a new session; an older
    // in-flight verification must never update its UI or continue to an RPC.
    _sessionGeneration++;
    if (_processing || _lastResult != null || _lastCode != null) {
      setState(() {
        _processing = false;
        _lastResult = null;
        _lastCode = null;
      });
    }
    unawaited(_syncCamera());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_barcodes.cancel());
    // Wait for a pending native start/stop before releasing the controller.
    unawaited(_cameraOperations.then((_) => _controller.dispose()).catchError((_) {}));
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_foreground || _processing || _lastResult != null) return;
    final code = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;
    await _verify(code);
  }

  bool _isCurrentSession(String userId, int generation) =>
      mounted && !_disposed && generation == _sessionGeneration &&
      ref.read(currentUserProvider)?.id == userId;

  Future<void> _verify(String code) async {
    if (_processing) return;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    final generation = _sessionGeneration;
    final connectivity = ref.read(connectivityServiceProvider);
    final repository = ref.read(ticketRepositoryProvider);
    setState(() {
      _processing = true;
      _lastCode = code;
    });
    await _syncCamera();
    if (!_isCurrentSession(userId, generation)) return;
    TicketVerification result;
    try {
      final online = await connectivity.isOnline;
      if (!_isCurrentSession(userId, generation)) return;
      result = online
          ? await repository.verifyTicket(ticketCode: code, eventId: widget.eventId)
          : const TicketVerification(outcome: VerificationOutcome.offline);
    } catch (_) {
      result = const TicketVerification(outcome: VerificationOutcome.unknown);
    }
    if (!_isCurrentSession(userId, generation)) return;
    setState(() {
      _lastResult = result;
      _processing = false;
    });
  }

  void _scanNext() {
    setState(() {
      _lastResult = null;
      _lastCode = null;
    });
    unawaited(_syncCamera());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(currentUserProvider.select((user) => user?.id), _sessionChanged);
    if (!_ready) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EPHeader(title: 'Camera access', onBack: () => Navigator.pop(context)),
                const Expanded(
                  child: EPEmptyState(
                    icon: Icons.camera_alt_outlined,
                    title: 'Allow camera access',
                    message: 'The camera is used only to read QR tickets while you scan. It stays off the rest of the time.',
                  ),
                ),
                EPPrimaryButton(label: 'Allow camera', trailingIcon: Icons.arrow_forward_rounded, onPressed: () {
                  setState(() => _ready = true);
                  unawaited(_syncCamera());
                }),
                const SizedBox(height: 10),
                EPOutlineButton(label: 'Not now', onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
        ),
      );
    }
    final result = _lastResult;
    if (result != null) return _resultScreen(context, result);
    if (_resetting) return const Scaffold(body: Center(child: EPLoadingState(message: 'Starting camera…')));
    if (_cameraFault) {
      return _cameraError(context, const MobileScannerException(errorCode: MobileScannerErrorCode.genericError));
    }
    final event = ref.watch(eventDetailProvider(widget.eventId)).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.abyss,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            key: ValueKey(_cameraGeneration),
            controller: _controller,
            errorBuilder: (context, error, child) => _cameraError(context, error),
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (state.error != null) return const SizedBox.shrink();
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('Scan tickets', style: AppTextStyles.h1.copyWith(color: AppColors.white))),
                          EPPill.neutral('Internet required', icon: Icons.wifi_rounded),
                        ],
                      ),
                      const Spacer(),
                      const Expanded(flex: 5, child: Center(child: _ScanFrame())),
                      const SizedBox(height: 12),
                      Text('Point the camera at the QR code', style: AppTextStyles.onBrand, textAlign: TextAlign.center),
                      if (event != null) ...[
                        const SizedBox(height: 12),
                        EPPill(label: event.title, icon: Icons.confirmation_number_outlined, background: AppColors.glassDark, foreground: AppColors.white, outlined: true),
                      ],
                      const Spacer(),
                      EPButton(
                        label: 'Stop scanning',
                        variant: EPButtonVariant.mint,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (_processing)
            const Positioned.fill(
              child: ColoredBox(color: Color(0x99012F34), child: EPSpinner(message: 'Verifying ticket…', onDark: true)),
            ),
        ],
      ),
    );
  }

  Widget _cameraError(BuildContext context, MobileScannerException error) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: EPEmptyState(
                  icon: denied ? Icons.no_photography_outlined : Icons.camera_alt_outlined,
                  title: denied ? 'Camera is turned off' : 'Camera unavailable',
                  message: denied
                      ? 'EventPulse cannot read tickets until camera access is allowed in your device settings.'
                      : 'The camera could not be started on this device.',
                ),
              ),
              if (denied) ...[
                EPPrimaryButton(
                  label: 'Open settings',
                  onPressed: () async {
                    final opened = await openAppSettings();
                    if (!opened && context.mounted) context.showError('Could not open device settings.');
                  },
                ),
                const SizedBox(height: 10),
              ],
              EPOutlineButton(label: 'Try camera again', onPressed: _retryCamera),
              const SizedBox(height: 10),
              EPOutlineButton(label: 'Back', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultScreen(BuildContext context, TicketVerification result) {
    final outcome = result.outcome;
    final success = outcome == VerificationOutcome.success;
    final showReceipt = success || outcome == VerificationOutcome.alreadyUsed;
    final (title, icon) = switch (outcome) {
      VerificationOutcome.success => ('Checked in', Icons.check_rounded),
      VerificationOutcome.alreadyUsed => ('Already checked in', Icons.warning_amber_rounded),
      VerificationOutcome.wrongEvent => ('Wrong event', Icons.block_rounded),
      VerificationOutcome.offline => ('No connection', Icons.wifi_off_rounded),
      VerificationOutcome.notAssigned => ('Not assigned', Icons.lock_outline_rounded),
      VerificationOutcome.invalid || VerificationOutcome.cancelledEvent => ('Ticket not valid', Icons.close_rounded),
      VerificationOutcome.unknown => ('Could not verify ticket', Icons.warning_amber_rounded),
    };
    return Scaffold(
      backgroundColor: success ? AppColors.deepTeal : Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(alignment: Alignment.center, children: [
                          EPOrbitRings(size: 220, color: success ? AppColors.mint : AppColors.teal),
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(color: success ? AppColors.mint : AppColors.abyss, shape: BoxShape.circle, boxShadow: AppColors.deepShadow),
                            child: Icon(icon, size: 40, color: success ? AppColors.abyss : AppColors.white),
                          ),
                        ]),
                        const SizedBox(height: 18),
                        Text(title, style: AppTextStyles.h2.copyWith(color: success ? AppColors.white : AppColors.abyss), textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(outcome.message, style: AppTextStyles.bodyMedium.copyWith(color: success ? AppColors.paleMint : AppColors.deepTeal), textAlign: TextAlign.center),
                        if (showReceipt && result.attendeeName != null) ...[
                          const SizedBox(height: 16),
                          Text('Attendee: ${result.attendeeName}',
                            style: AppTextStyles.title.copyWith(color: success ? AppColors.white : AppColors.abyss),
                            textAlign: TextAlign.center),
                        ],
                        if (showReceipt && result.checkedInAt != null) ...[
                          const SizedBox(height: 6),
                          Text('Checked in: ${Formatters.dateTime(result.checkedInAt)}',
                            style: AppTextStyles.bodyMedium.copyWith(color: success ? AppColors.paleMint : AppColors.deepTeal),
                            textAlign: TextAlign.center),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              EPButton(
                label: outcome == VerificationOutcome.offline ? 'Try again' : 'Scan next',
                isLoading: _processing,
                variant: success ? EPButtonVariant.mint : EPButtonVariant.primary,
                trailingIcon: Icons.arrow_forward_rounded,
                onPressed: _processing
                    ? null
                    : outcome == VerificationOutcome.offline && _lastCode != null
                        ? () => _verify(_lastCode!)
                        : _scanNext,
              ),
              const SizedBox(height: 10),
              if (success)
                EPButton(label: 'Done', variant: EPButtonVariant.mint, onPressed: () => Navigator.pop(context))
              else
                EPOutlineButton(label: 'Done', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanFrame extends StatefulWidget {
  const _ScanFrame();
  @override
  State<_ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<_ScanFrame> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _animation.stop();
      _animation.value = 0.5;
    } else if (!_animation.isAnimating) {
      _animation.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
        final size = math.min(280.0, math.min(constraints.maxWidth, constraints.maxHeight));
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _CornerPainter())),
              AnimatedBuilder(
                animation: _animation,
                builder: (context, _) => Positioned(
                  left: 14,
                  right: 14,
                  top: 12 + _animation.value * math.max(0.0, size - 24),
                  child: Container(height: 2, color: AppColors.mint.withOpacity(0.8)),
                ),
              ),
            ],
          ),
        );
      });
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.mint..strokeWidth = 4..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    const length = 36.0;
    final path = Path()
      ..moveTo(0, length)..lineTo(0, 0)..lineTo(length, 0)
      ..moveTo(size.width - length, 0)..lineTo(size.width, 0)..lineTo(size.width, length)
      ..moveTo(0, size.height - length)..lineTo(0, size.height)..lineTo(length, size.height)
      ..moveTo(size.width - length, size.height)..lineTo(size.width, size.height)..lineTo(size.width, size.height - length);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
