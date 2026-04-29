import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/auth_provider.dart';
import '../../models/attendance_model.dart';
import '../../services/qr_service.dart';
import '../../services/firestore_service.dart';
import 'selfie_verification_screen.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// QR Scanner Screen
/// Scans dynamic QR codes displayed by the doctor in the classroom.
/// After successful QR validation, creates a pending attendance record
/// and navigates to the selfie verification step.
/// ═══════════════════════════════════════════════════════════════════════

class QrScannerScreen extends StatefulWidget {
  final String? courseName;

  const QrScannerScreen({super.key, this.courseName});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with SingleTickerProviderStateMixin {
  // ─── Controllers & Services ──────────────────────────────
  MobileScannerController? _scannerController;
  final QrService _qrService = QrService();
  final FirestoreService _firestoreService = FirestoreService();
  final Uuid _uuid = const Uuid();

  // ─── State ───────────────────────────────────────────────
  bool _isProcessing = false;
  bool _hasScanned = false;
  bool _hasNavigated = false;

  // Scan line animation
  late AnimationController _scanLineController;
  late Animation<double> _scanLineAnimation;

  @override
  void initState() {
    super.initState();

    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _scanLineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _scanLineController,
        curve: Curves.easeInOut,
      ),
    );

    _initScanner();
  }

  void _initScanner() {
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // QR DETECTION & VALIDATION
  // ═══════════════════════════════════════════════════════════

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing || _hasScanned) return;

    final barcodes = capture.barcodes;
    if (barcodes.isEmpty || barcodes.first.rawValue == null) return;

    final qrData = barcodes.first.rawValue!;

    // Quick check: must look like our JSON format
    if (!qrData.contains('sessionId') || !qrData.contains('token')) {
      return;
    }

    _processQrCode(qrData);
  }

  Future<void> _processQrCode(String qrData) async {
    setState(() {
      _isProcessing = true;
      _hasScanned = true;
    });

    // Haptic feedback
    HapticFeedback.mediumImpact();

    // Pause scanner
    _scannerController?.stop();

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.currentUser;

      if (user == null) {
        _showResult(
          success: false,
          message: context.tr('pleaseLoginFirst'),
        );
        return;
      }

      // Validate QR code
      final result = await _qrService.validateQrData(
        qrData: qrData,
        studentId: user.studentId ?? '',
        studentUid: user.uid,
      );

      if (!mounted) return;

      if (result.isValid) {
        // Create pending attendance record
        final recordId = _uuid.v4();
        final attendance = AttendanceModel(
          recordId: recordId,
          sessionId: result.sessionId!,
          courseId: result.courseId!,
          studentId: user.studentId ?? '',
          studentUid: user.uid,
          studentName: user.name,
          qrVerified: true,
          faceVerified: false,
          confidenceScore: 0.0,
          timestamp: DateTime.now(),
          status: 'pending',
        );

        await _firestoreService.createAttendance(attendance);

        if (!mounted) return;

        _showResult(
          success: true,
          message: context.tr('qrVerified'),
          sessionId: result.sessionId,
          courseId: result.courseId,
          recordId: recordId,
        );
      } else {
        _showResult(
          success: false,
          message: context.tr(result.message),
        );
      }
    } catch (e) {
      debugPrint('QrScanner: Processing error - $e');
      if (mounted) {
        _showResult(
          success: false,
          message: context.tr('qrVerifyError'),
        );
      }
    }
  }



  // ═══════════════════════════════════════════════════════════
  // RESULT DISPLAY
  // ═══════════════════════════════════════════════════════════

  void _showResult({
    required bool success,
    required String message,
    String? sessionId,
    String? courseId,
    String? recordId,
  }) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ResultSheet(
        success: success,
        message: message,
        onAction: () {
          Navigator.of(ctx).pop();
          if (success && sessionId != null && courseId != null) {
            _navigateToSelfieVerification(
              sessionId: sessionId,
              courseId: courseId,
              recordId: recordId!,
            );
          } else {
            _resumeScanner();
          }
        },
      ),
    );

    // Auto-navigate for success after 1.5 seconds
    if (success) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && !_hasNavigated && Navigator.of(context).canPop()) {
          // Close bottom sheet and navigate
          Navigator.of(context).pop();
          if (sessionId != null && courseId != null) {
            _navigateToSelfieVerification(
              sessionId: sessionId,
              courseId: courseId,
              recordId: recordId!,
            );
          }
        }
      });
    }
  }

  void _navigateToSelfieVerification({
    required String sessionId,
    required String courseId,
    required String recordId,
  }) {
    if (_hasNavigated) return;
    _hasNavigated = true;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SelfieVerificationScreen(
          sessionId: sessionId,
          courseId: courseId,
          recordId: recordId,
        ),
      ),
    );
  }

  void _resumeScanner() {
    setState(() {
      _isProcessing = false;
      _hasScanned = false;
    });
    _scannerController?.start();
  }

  void _toggleFlash() {
    _scannerController?.toggleTorch();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          _buildCameraPreview(),

          // Scan overlay
          _buildScanOverlay(),

          // Top bar
          _buildTopBar(),

          // Bottom instruction
          _buildBottomInstruction(),

          // Processing overlay
          if (_isProcessing) _buildProcessingOverlay(),
        ],
      ),
    );
  }

  // ─── Camera Preview ──────────────────────────────────────

  Widget _buildCameraPreview() {
    if (_scannerController == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return MobileScanner(
      controller: _scannerController!,
      onDetect: _onDetect,
      errorBuilder: (context, error) {
        return _buildCameraError(error);
      },
    );
  }

  Widget _buildCameraError(MobileScannerException error) {
    String message;
    if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
      message = context.tr('cameraPermission');
    } else {
      message = context.tr('cameraFailed');
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                size: 40,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              label: Text(context.tr('back')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Scan Overlay ────────────────────────────────────────

  Widget _buildScanOverlay() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scanAreaSize = constraints.maxWidth * 0.7;
        final scanAreaTop =
            (constraints.maxHeight - scanAreaSize) / 2;

        return Stack(
          children: [
            // Semi-transparent overlay with hole
            CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _ScanOverlayPainter(
                scanAreaSize: scanAreaSize,
                scanAreaTop: scanAreaTop,
              ),
            ),

            // Corner brackets
            Positioned(
              top: scanAreaTop,
              left: (constraints.maxWidth - scanAreaSize) / 2,
              child: SizedBox(
                width: scanAreaSize,
                height: scanAreaSize,
                child: CustomPaint(
                  painter: _CornerBracketsPainter(
                    color: _hasScanned ? AppColors.success : AppColors.primary,
                  ),
                ),
              ),
            ),

            // Animated scan line
            if (!_hasScanned)
              AnimatedBuilder(
                animation: _scanLineAnimation,
                builder: (context, _) {
                  return Positioned(
                    top: scanAreaTop +
                        (_scanLineAnimation.value * (scanAreaSize - 4)),
                    left: (constraints.maxWidth - scanAreaSize) / 2 + 16,
                    child: Container(
                      width: scanAreaSize - 32,
                      height: 2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.0),
                            AppColors.primary,
                            AppColors.primary.withValues(alpha: 0.0),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.5),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  // ─── Top Bar ─────────────────────────────────────────────

  Widget _buildTopBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.paddingMd,
          AppConstants.paddingSm,
          AppConstants.paddingMd,
          0,
        ),
        child: Row(
          children: [
            // Back button
            _buildCircleButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.of(context).pop(),
            ),

            const Spacer(),

            // Course name if known
            if (widget.courseName != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusFull,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: Text(
                  widget.courseName!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            const Spacer(),

            // Flash toggle
            _buildCircleButton(
              icon: Icons.flash_auto_rounded,
              onTap: _toggleFlash,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.3)
              : Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive
                ? AppColors.primary
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? AppColors.primary : Colors.white,
          size: 22,
        ),
      ),
    );
  }

  // ─── Bottom Instruction ──────────────────────────────────

  Widget _buildBottomInstruction() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.paddingLg,
            AppConstants.paddingMd,
            AppConstants.paddingLg,
            AppConstants.paddingLg,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.qr_code_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        context.tr('pointCameraToQr'),
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Processing Overlay ──────────────────────────────────

  Widget _buildProcessingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppConstants.paddingXl),
          margin: const EdgeInsets.all(AppConstants.paddingLg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusXl),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 20),
              Text(
                context.tr('verifyingQr'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Verifying QR Code...',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Scan Overlay Painter
// ═══════════════════════════════════════════════════════════════════════

class _ScanOverlayPainter extends CustomPainter {
  final double scanAreaSize;
  final double scanAreaTop;

  _ScanOverlayPainter({
    required this.scanAreaSize,
    required this.scanAreaTop,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.6);

    final scanLeft = (size.width - scanAreaSize) / 2;
    final scanRight = scanLeft + scanAreaSize;
    final scanBottom = scanAreaTop + scanAreaSize;

    // Top region
    canvas.drawRect(
      Rect.fromLTRB(0, 0, size.width, scanAreaTop),
      paint,
    );

    // Bottom region
    canvas.drawRect(
      Rect.fromLTRB(0, scanBottom, size.width, size.height),
      paint,
    );

    // Left region
    canvas.drawRect(
      Rect.fromLTRB(0, scanAreaTop, scanLeft, scanBottom),
      paint,
    );

    // Right region
    canvas.drawRect(
      Rect.fromLTRB(scanRight, scanAreaTop, size.width, scanBottom),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanOverlayPainter oldDelegate) {
    return oldDelegate.scanAreaSize != scanAreaSize ||
        oldDelegate.scanAreaTop != scanAreaTop;
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Corner Brackets Painter
// ═══════════════════════════════════════════════════════════════════════

class _CornerBracketsPainter extends CustomPainter {
  final Color color;

  _CornerBracketsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const bracketLength = 30.0;

    // Top-left
    canvas.drawLine(
      const Offset(0, bracketLength),
      const Offset(0, 0),
      paint,
    );
    canvas.drawLine(
      const Offset(0, 0),
      const Offset(bracketLength, 0),
      paint,
    );

    // Top-right
    canvas.drawLine(
      Offset(size.width - bracketLength, 0),
      Offset(size.width, 0),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width, bracketLength),
      paint,
    );

    // Bottom-left
    canvas.drawLine(
      Offset(0, size.height - bracketLength),
      Offset(0, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height),
      Offset(bracketLength, size.height),
      paint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(size.width - bracketLength, size.height),
      Offset(size.width, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - bracketLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketsPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Result Bottom Sheet
// ═══════════════════════════════════════════════════════════════════════

class _ResultSheet extends StatefulWidget {
  final bool success;
  final String message;
  final VoidCallback onAction;

  const _ResultSheet({
    required this.success,
    required this.message,
    required this.onAction,
  });

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _scaleAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _iconController,
        curve: Curves.elasticOut,
      ),
    );

    _iconController.forward();
  }

  @override
  void dispose() {
    _iconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingLg,
        AppConstants.paddingMd,
        AppConstants.paddingLg,
        AppConstants.paddingXl,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.borderRadiusXl),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Animated icon
          AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                child: child,
              );
            },
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: (widget.success ? AppColors.success : AppColors.error)
                    .withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.success
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                color: widget.success ? AppColors.success : AppColors.error,
                size: 48,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Message
          Text(
            widget.message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // Action button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: widget.onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    widget.success ? AppColors.success : AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                widget.success ? context.tr('continue_') : context.tr('tryAgain'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
